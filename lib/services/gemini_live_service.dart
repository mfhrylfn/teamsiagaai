import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/first_aid_data.dart';
import 'gemini_config_service.dart';

enum GeminiLiveConnectionState {
  idle,
  connecting,
  reconnecting,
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
typedef LiveReconnectDelay = Future<void> Function(Duration duration);

/// Klien WebSocket untuk Gemini Live API (`gemini-4-live`) pada sesi panggilan darurat.
///
/// Seluruh sesi berjalan real-time tanpa mode simulasi/mock.
class GeminiLiveService {
  GeminiLiveService({
    GeminiConfigService? configService,
    LiveWebSocketConnector? webSocketConnector,
    LiveReconnectDelay? reconnectDelay,
  })  : _config = configService ?? GeminiConfigService.instance,
        _connector = webSocketConnector ?? WebSocketChannel.connect,
        _reconnectDelay = reconnectDelay ?? Future<void>.delayed;

  static const int maxReconnectAttempts = 3;

  final GeminiConfigService _config;
  final LiveWebSocketConnector _connector;
  final LiveReconnectDelay _reconnectDelay;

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
  bool _manualDisconnect = false;
  bool _isReconnecting = false;
  int _reconnectAttempt = 0;
  int _sessionGeneration = 0;
  String? _resumptionHandle;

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
5. Setiap kali menilai atau memperbarui tingkat kegawatan kondisi korban, panggil fungsi `report_triage` (`safe`, `caution`, atau `emergency`) dengan alasan singkat.
''';

  Future<void> connect({bool isReconnect = false}) async {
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

    _manualDisconnect = false;
    if (!isReconnect) {
      _reconnectAttempt = 0;
      _resumptionHandle = null;
    }
    final generation = ++_sessionGeneration;
    await _closeSocketOnly();
    if (_isDisposed || generation != _sessionGeneration) return;

    _setupCompleted = false;
    _currentAiTurn = '';
    _currentUserTurn = '';

    _emit(
      _snapshot.copyWith(
        connectionState: isReconnect
            ? GeminiLiveConnectionState.reconnecting
            : GeminiLiveConnectionState.connecting,
        aiCaption: isReconnect
            ? 'Menyambung ulang panggilan AI...'
            : 'Menghubungkan ke Gemini Live AI...',
        errorMessage: null,
      ),
    );

    try {
      final channel = _connector(_config.buildLiveWebSocketUri());
      _channel = channel;
      await channel.ready;
      if (_isDisposed || _manualDisconnect || generation != _sessionGeneration) {
        await channel.sink.close();
        return;
      }

      _wsSubscription = channel.stream.listen(
        _handleServerEvent,
        onError: (Object error) {
          if (_isDisposed || _manualDisconnect) return;
          _setupCompleted = false;
          _scheduleReconnect(
            generation,
            failureMessage: 'Koneksi Gemini Live terputus: $error',
          );
        },
        onDone: () {
          if (_isDisposed || _manualDisconnect) return;
          _setupCompleted = false;
          if (_snapshot.connectionState != GeminiLiveConnectionState.closed &&
              _snapshot.connectionState != GeminiLiveConnectionState.error) {
            _scheduleReconnect(
              generation,
              failureMessage: 'Koneksi Gemini Live berakhir.',
            );
          }
        },
      );

      final setupMessage = buildSetupPayload(
        resumptionHandle: _resumptionHandle,
      );
      channel.sink.add(jsonEncode(setupMessage));
    } catch (e) {
      if (_isDisposed || _manualDisconnect) return;
      _setupCompleted = false;
      _scheduleReconnect(
        generation,
        failureMessage: 'Gagal menyambung ke Gemini Live: $e',
      );
    }
  }

  Future<void> _scheduleReconnect(
    int generation, {
    required String failureMessage,
  }) async {
    if (_isDisposed ||
        _manualDisconnect ||
        _isReconnecting ||
        generation != _sessionGeneration) {
      return;
    }

    if (_reconnectAttempt >= maxReconnectAttempts) {
      _emit(
        _snapshot.copyWith(
          connectionState: GeminiLiveConnectionState.error,
          isAiSpeaking: false,
          aiCaption:
              'Koneksi panggilan AI terputus. Coba sambungkan ulang.',
          errorMessage: failureMessage,
        ),
      );
      return;
    }

    _isReconnecting = true;
    final attempt = _reconnectAttempt;
    _reconnectAttempt++;
    final backoff = Duration(seconds: 1 << attempt); // 1s, 2s, 4s

    _emit(
      _snapshot.copyWith(
        connectionState: GeminiLiveConnectionState.reconnecting,
        isAiSpeaking: false,
        aiCaption:
            'Menyambung ulang sesi AI ($_reconnectAttempt/$maxReconnectAttempts)...',
        errorMessage: null,
      ),
    );

    try {
      await _reconnectDelay(backoff);
      if (_isDisposed ||
          _manualDisconnect ||
          generation != _sessionGeneration) {
        return;
      }
      _isReconnecting = false;
      await connect(isReconnect: true);
    } finally {
      _isReconnecting = false;
    }
  }

  /// Menyusun payload `BidiGenerateContentSetup` sesuai spesifikasi Live API v1beta.
  @visibleForTesting
  static Map<String, dynamic> buildSetupPayload({String? resumptionHandle}) {
    final cleanHandle = resumptionHandle?.trim() ?? '';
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
        'contextWindowCompression': {
          'slidingWindow': <String, dynamic>{},
        },
        'sessionResumption': cleanHandle.isNotEmpty
            ? {'handle': cleanHandle}
            : <String, dynamic>{},
        'tools': [
          {
            'functionDeclarations': [
              {
                'name': 'report_triage',
                'description':
                    'Laporkan tingkat kegawatan korban saat ini berdasarkan suara dan kamera.',
                'parameters': {
                  'type': 'OBJECT',
                  'properties': {
                    'level': {
                      'type': 'STRING',
                      'enum': ['safe', 'caution', 'emergency'],
                      'description':
                          'safe=aman dirawat, caution=waspada, emergency=darurat 112',
                    },
                    'reason': {
                      'type': 'STRING',
                      'description': 'Alasan singkat penilaian triase.',
                    },
                  },
                  'required': ['level'],
                },
              },
            ],
          },
        ],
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
      final wasReconnect =
          _snapshot.connectionState == GeminiLiveConnectionState.reconnecting;
      _setupCompleted = true;
      _reconnectAttempt = 0;
      _emit(
        _snapshot.copyWith(
          connectionState: GeminiLiveConnectionState.connected,
          aiCaption: wasReconnect
              ? (_snapshot.aiCaption.startsWith('Menyambung ulang')
                  ? 'Sesi AI tersambung kembali. Silakan lanjutkan.'
                  : _snapshot.aiCaption)
              : 'Aku Bantu AI sudah terhubung. Ceritakan keadaannya atau arahkan kamera ke area luka.',
          errorMessage: null,
        ),
      );
      return;
    }

    final resumptionUpdate = msg['sessionResumptionUpdate'];
    if (resumptionUpdate is Map) {
      final resumable = resumptionUpdate['resumable'] == true;
      final newHandle = resumptionUpdate['newHandle']?.toString().trim();
      if (resumable && newHandle != null && newHandle.isNotEmpty) {
        _resumptionHandle = newHandle;
      }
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
      _setupCompleted = false;
      _scheduleReconnect(
        _sessionGeneration,
        failureMessage: 'Sesi Live berakhir (goAway).',
      );
      return;
    }

    final toolCall = msg['toolCall'];
    if (toolCall is Map && toolCall['functionCalls'] is List) {
      _handleToolCalls(toolCall['functionCalls'] as List);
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

  void _handleToolCalls(List calls) {
    final responses = <Map<String, dynamic>>[];
    TriageLevel? updatedTriage;

    for (final call in calls) {
      if (call is! Map) continue;
      final name = call['name']?.toString();
      final id = call['id']?.toString() ?? '';
      if (name == 'report_triage') {
        final args = call['args'];
        final levelRaw =
            args is Map ? args['level']?.toString().toLowerCase().trim() : null;
        updatedTriage = switch (levelRaw) {
          'safe' => TriageLevel.safe,
          'caution' => TriageLevel.caution,
          'emergency' => TriageLevel.emergency,
          _ => updatedTriage,
        };
        responses.add({
          if (id.isNotEmpty) 'id': id,
          'name': 'report_triage',
          'response': {'ok': true, 'level': levelRaw ?? 'unknown'},
        });
      }
    }

    if (responses.isNotEmpty) {
      _sendJson({
        'toolResponse': {'functionResponses': responses},
      });
    }
    if (updatedTriage != null) {
      _emit(_snapshot.copyWith(detectedTriage: updatedTriage));
    }
  }

  static final RegExp _conditionalLeadRegex = RegExp(
    r'\b(?:kalau|jika|bila|apabila|seandainya)\b',
    caseSensitive: false,
  );

  static bool _hasUnconditionalKeyword(String lower, List<String> keywords) {
    for (final kw in keywords) {
      final idx = lower.indexOf(kw);
      if (idx == -1) continue;
      final prefixStart = idx >= 36 ? idx - 36 : 0;
      final prefix = lower.substring(prefixStart, idx);
      if (_conditionalLeadRegex.hasMatch(prefix)) {
        continue;
      }
      return true;
    }
    return false;
  }

  static TriageLevel? _inferTriageFromText(String text) {
    final lower = text.toLowerCase();
    if (_hasUnconditionalKeyword(lower, const [
      '112',
      'darurat',
      'tidak bernapas',
      'tidak sadar',
      'nyeri dada',
      'sesak berat',
      'perdarahan',
    ])) {
      return TriageLevel.emergency;
    }
    if (_hasUnconditionalKeyword(lower, const [
      'waspada',
      'lepuh',
      'pantau',
      'luka bakar',
      'klinik',
    ])) {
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

  Future<void> _closeSocketOnly() async {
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
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _sessionGeneration++;
    await _closeSocketOnly();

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
