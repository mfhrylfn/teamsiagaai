import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/first_aid_data.dart';
import 'gemini_config_service.dart';

enum GeminiLiveConnectionState {
  idle,
  connecting,
  connected,
  error,
  closed,
}

class GeminiLiveSnapshot {
  const GeminiLiveSnapshot({
    required this.connectionState,
    required this.aiCaption,
    required this.userTranscript,
    required this.isAiSpeaking,
    required this.detectedTriage,
    this.errorMessage,
  });

  final GeminiLiveConnectionState connectionState;
  final String aiCaption;
  final String userTranscript;
  final bool isAiSpeaking;
  final TriageLevel? detectedTriage;
  final String? errorMessage;

  GeminiLiveSnapshot copyWith({
    GeminiLiveConnectionState? connectionState,
    String? aiCaption,
    String? userTranscript,
    bool? isAiSpeaking,
    TriageLevel? detectedTriage,
    String? errorMessage,
  }) {
    return GeminiLiveSnapshot(
      connectionState: connectionState ?? this.connectionState,
      aiCaption: aiCaption ?? this.aiCaption,
      userTranscript: userTranscript ?? this.userTranscript,
      isAiSpeaking: isAiSpeaking ?? this.isAiSpeaking,
      detectedTriage: detectedTriage ?? this.detectedTriage,
      errorMessage: errorMessage,
    );
  }
}

typedef LiveWebSocketConnector = WebSocketChannel Function(Uri uri);

/// Klien WebSocket untuk Gemini Live API (`gemini-4-live`) pada sesi panggilan darurat.
///
/// Seluruh sesi berjalan real-time tanpa mode simulasi/mock.
class GeminiLiveService {
  GeminiLiveService({
    GeminiConfigService? configService,
    LiveWebSocketConnector? webSocketConnector,
  })  : _config = configService ?? GeminiConfigService.instance,
        _connector = webSocketConnector ?? WebSocketChannel.connect;

  final GeminiConfigService _config;
  final LiveWebSocketConnector _connector;

  final StreamController<GeminiLiveSnapshot> _stateController =
      StreamController<GeminiLiveSnapshot>.broadcast();
  final StreamController<Uint8List> _audioOutController =
      StreamController<Uint8List>.broadcast();
  final StreamController<void> _interruptController =
      StreamController<void>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSubscription;
  bool _setupCompleted = false;
  bool _isDisposed = false;

  final List<String> _transcriptHistory = [];
  String _currentAiTurn = '';
  String _currentUserTurn = '';

  GeminiLiveSnapshot _snapshot = const GeminiLiveSnapshot(
    connectionState: GeminiLiveConnectionState.idle,
    aiCaption:
        'Menghubungkan ke Aku Bantu AI... Arahkan kamera ke korban atau ceritakan kondisinya.',
    userTranscript: '',
    isAiSpeaking: false,
    detectedTriage: null,
  );

  Stream<GeminiLiveSnapshot> get stateStream => _stateController.stream;
  Stream<Uint8List> get audioOutputStream => _audioOutController.stream;
  Stream<void> get interruptionStream => _interruptController.stream;
  GeminiLiveSnapshot get currentSnapshot => _snapshot;
  List<String> get transcriptHistory => List.unmodifiable(_transcriptHistory);
  bool get isConnected =>
      _snapshot.connectionState == GeminiLiveConnectionState.connected &&
      _setupCompleted;

  static const String _liveSystemInstruction = '''
Kamu adalah "Aku Bantu", asisten panggilan darurat pertolongan pertama berbahasa Indonesia.
Bicaralah dengan suara yang tenang, santai, hangat, dan instruksi pendek (maksimal 2-3 kalimat per giliran agar mudah diikuti orang yang panik).
Gunakan bahasa Indonesia sehari-hari yang lugas — hindari istilah medis yang rumit.
Kamu bisa melihat kamera pengguna dan mendengar suara mereka secara langsung.
Prioritasmu:
1. Pastikan korban aman, cek kesadaran, napas, dan apakah ada perdarahan berat.
2. Jika melihat/mendengar tanda bahaya (nyeri dada, sesak napas berat, pingsan lama/tidak sadar, darah deras, tersedak total, luka bakar luas), arahkan segera telepon 112 sambil memandu langkah awal.
3. Berikan 1 langkah konkret dulu, lalu konfirmasi kondisi korban.
4. Ingatkan dengan wajar bahwa kamu membantu pertolongan awal, bukan pengganti tenaga medis profesional.
''';

  Future<void> connect() async {
    if (_isDisposed) return;

    if (!_config.hasApiKey) {
      _emit(
        _snapshot.copyWith(
          connectionState: GeminiLiveConnectionState.error,
          isAiSpeaking: false,
          aiCaption:
              'Gemini API Key belum diatur. Atur API Key terlebih dahulu untuk memulai panggilan AI.',
          errorMessage: 'API key Gemini belum diatur.',
        ),
      );
      return;
    }

    await disconnect();
    _setupCompleted = false;
    _currentAiTurn = '';
    _currentUserTurn = '';

    _emit(
      _snapshot.copyWith(
        connectionState: GeminiLiveConnectionState.connecting,
        aiCaption: 'Menghubungkan ke Gemini Live AI...',
        errorMessage: null,
      ),
    );

    try {
      final channel = _connector(_config.buildLiveWebSocketUri());
      _channel = channel;
      await channel.ready;
      if (_isDisposed) {
        await channel.sink.close();
        return;
      }

      _wsSubscription = channel.stream.listen(
        _handleServerEvent,
        onError: (Object error) {
          if (_isDisposed) return;
          _setupCompleted = false;
          _emit(
            _snapshot.copyWith(
              connectionState: GeminiLiveConnectionState.error,
              isAiSpeaking: false,
              aiCaption: 'Koneksi panggilan AI terputus. Coba sambungkan ulang.',
              errorMessage: 'Koneksi Gemini Live terputus: $error',
            ),
          );
        },
        onDone: () {
          if (_isDisposed) return;
          _setupCompleted = false;
          if (_snapshot.connectionState != GeminiLiveConnectionState.closed &&
              _snapshot.connectionState != GeminiLiveConnectionState.error) {
            _emit(
              _snapshot.copyWith(
                connectionState: GeminiLiveConnectionState.closed,
                isAiSpeaking: false,
              ),
            );
          }
        },
      );

      final setupMessage = buildSetupPayload();
      channel.sink.add(jsonEncode(setupMessage));
    } catch (e) {
      if (_isDisposed) return;
      _setupCompleted = false;
      _emit(
        _snapshot.copyWith(
          connectionState: GeminiLiveConnectionState.error,
          isAiSpeaking: false,
          aiCaption:
              'Tidak dapat tersambung ke Gemini Live. Periksa koneksi internet dan API Key Anda.',
          errorMessage: 'Gagal menyambung ke Gemini Live: $e',
        ),
      );
    }
  }

  /// Menyusun payload `BidiGenerateContentSetup` sesuai spesifikasi Live API v1beta.
  @visibleForTesting
  static Map<String, dynamic> buildSetupPayload() {
    return {
      'setup': {
        'model': 'models/${GeminiConfigService.liveModel}',
        'generationConfig': {
          'responseModalities': ['AUDIO'],
          'speechConfig': {
            'voiceConfig': {
              'prebuiltVoiceConfig': {
                'voiceName': 'Kore',
              },
            },
          },
        },
        'systemInstruction': {
          'parts': [
            {'text': _liveSystemInstruction},
          ],
        },
        'inputAudioTranscription': <String, dynamic>{},
        'outputAudioTranscription': <String, dynamic>{},
      },
    };
  }

  void sendAudioChunk(Uint8List pcm16Bytes) {
    if (!isConnected || pcm16Bytes.isEmpty) return;
    _sendJson({
      'realtimeInput': {
        'audio': {
          'data': base64Encode(pcm16Bytes),
          'mimeType': 'audio/pcm;rate=16000',
        },
      },
    });
  }

  void sendAudioStreamEnd() {
    if (!isConnected) return;
    _sendJson({
      'realtimeInput': {
        'audioStreamEnd': true,
      },
    });
  }

  void sendVideoFrame(Uint8List jpegBytes, {String mimeType = 'image/jpeg'}) {
    if (!isConnected || jpegBytes.isEmpty) return;
    _sendJson({
      'realtimeInput': {
        'video': {
          'data': base64Encode(jpegBytes),
          'mimeType': mimeType,
        },
      },
    });
  }

  void sendText(String text) {
    final trimmed = text.trim();
    if (!isConnected || trimmed.isEmpty) return;
    _transcriptHistory.add('Penolong: $trimmed');
    _sendJson({
      'realtimeInput': {
        'text': trimmed,
      },
    });
  }

  void _sendJson(Map<String, dynamic> payload) {
    final channel = _channel;
    if (channel == null || _isDisposed) return;
    try {
      channel.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _handleServerEvent(dynamic rawEvent) {
    if (_isDisposed) return;
    late final String jsonStr;
    if (rawEvent is String) {
      jsonStr = rawEvent;
    } else if (rawEvent is List<int>) {
      jsonStr = utf8.decode(rawEvent);
    } else {
      return;
    }

    Map<String, dynamic>? msg;
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map<String, dynamic>) {
        msg = decoded;
      }
    } catch (_) {
      return;
    }
    if (msg == null) return;

    if (msg.containsKey('setupComplete')) {
      _setupCompleted = true;
      _emit(
        _snapshot.copyWith(
          connectionState: GeminiLiveConnectionState.connected,
          aiCaption:
              'Aku Bantu AI sudah terhubung. Ceritakan keadaannya atau arahkan kamera ke area luka.',
          errorMessage: null,
        ),
      );
      return;
    }

    final errorObj = msg['error'];
    if (errorObj is Map) {
      final errMsg =
          errorObj['message']?.toString() ?? 'Terjadi kesalahan Gemini Live.';
      _emit(
        _snapshot.copyWith(
          connectionState: GeminiLiveConnectionState.error,
          isAiSpeaking: false,
          aiCaption: 'Koneksi AI bermasalah: $errMsg',
          errorMessage: errMsg,
        ),
      );
      return;
    }

    if (msg.containsKey('goAway')) {
      _emit(
        _snapshot.copyWith(
          aiCaption:
              '${_snapshot.aiCaption}\n(Sesi akan segera disegarkan oleh server.)',
        ),
      );
      return;
    }

    final serverContent = msg['serverContent'];
    if (serverContent is Map<String, dynamic>) {
      var nextCaption = _snapshot.aiCaption;
      var nextUserTranscript = _snapshot.userTranscript;
      var nextSpeaking = _snapshot.isAiSpeaking;
      var nextTriage = _snapshot.detectedTriage;

      if (serverContent['interrupted'] == true) {
        if (!_interruptController.isClosed) {
          _interruptController.add(null);
        }
        nextSpeaking = false;
        _flushAiTurn();
      }

      final modelTurn = serverContent['modelTurn'];
      if (modelTurn is Map && modelTurn['parts'] is List) {
        final parts = modelTurn['parts'] as List;
        for (final part in parts) {
          if (part is! Map) continue;
          final inlineData = part['inlineData'];
          if (inlineData is Map && inlineData['data'] is String) {
            final b64 = inlineData['data'] as String;
            if (b64.isNotEmpty && !_audioOutController.isClosed) {
              try {
                _audioOutController.add(base64Decode(b64));
                nextSpeaking = true;
              } catch (_) {}
            }
          }
          final text = part['text'];
          if (text is String && text.trim().isNotEmpty) {
            _currentAiTurn = '$_currentAiTurn$text';
            nextCaption = _currentAiTurn.trim();
          }
        }
      }

      final inputTx = serverContent['inputTranscription'];
      if (inputTx is Map && inputTx['text'] is String) {
        final chunk = inputTx['text'] as String;
        if (chunk.isNotEmpty) {
          _currentUserTurn = '$_currentUserTurn$chunk';
          nextUserTranscript = _currentUserTurn.trim();
        }
      }

      final outputTx = serverContent['outputTranscription'];
      if (outputTx is Map && outputTx['text'] is String) {
        final chunk = outputTx['text'] as String;
        if (chunk.isNotEmpty) {
          _currentAiTurn = '$_currentAiTurn$chunk';
          nextCaption = _currentAiTurn.trim();
          nextTriage = _inferTriageFromText(nextCaption) ?? nextTriage;
        }
      }

      if (serverContent['turnComplete'] == true ||
          serverContent['generationComplete'] == true) {
        nextSpeaking = false;
        _flushUserTurn();
        _flushAiTurn();
      }

      _emit(
        _snapshot.copyWith(
          aiCaption: nextCaption,
          userTranscript: nextUserTranscript,
          isAiSpeaking: nextSpeaking,
          detectedTriage: nextTriage,
        ),
      );
    }
  }

  void _flushUserTurn() {
    final text = _currentUserTurn.trim();
    if (text.isNotEmpty) {
      _transcriptHistory.add('Penolong: $text');
    }
    _currentUserTurn = '';
  }

  void _flushAiTurn() {
    final text = _currentAiTurn.trim();
    if (text.isNotEmpty) {
      _transcriptHistory.add('AI: $text');
    }
    _currentAiTurn = '';
  }

  static TriageLevel? _inferTriageFromText(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('112') ||
        lower.contains('darurat') ||
        lower.contains('tidak bernapas') ||
        lower.contains('tidak sadar') ||
        lower.contains('nyeri dada') ||
        lower.contains('sesak berat') ||
        lower.contains('perdarahan')) {
      return TriageLevel.emergency;
    }
    if (lower.contains('waspada') ||
        lower.contains('lepuh') ||
        lower.contains('pantau') ||
        lower.contains('luka bakar') ||
        lower.contains('klinik')) {
      return TriageLevel.caution;
    }
    return null;
  }

  void _emit(GeminiLiveSnapshot snapshot) {
    _snapshot = snapshot;
    if (!_stateController.isClosed) {
      _stateController.add(snapshot);
    }
  }

  Future<void> disconnect() async {
    _flushUserTurn();
    _flushAiTurn();
    _setupCompleted = false;

    final sub = _wsSubscription;
    _wsSubscription = null;
    await sub?.cancel();

    final channel = _channel;
    _channel = null;
    if (channel != null) {
      try {
        await channel.sink.close();
      } catch (_) {}
    }

    if (!_isDisposed &&
        _snapshot.connectionState != GeminiLiveConnectionState.error) {
      _emit(
        _snapshot.copyWith(
          connectionState: GeminiLiveConnectionState.closed,
          isAiSpeaking: false,
        ),
      );
    }
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await disconnect();
    await _stateController.close();
    await _audioOutController.close();
    await _interruptController.close();
  }
}
