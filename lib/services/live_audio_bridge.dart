import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridge audio dupleks penuh (16 kHz PCM16 mic input + 24 kHz PCM16 speaker output)
/// melalui channel native Android (`MainActivity.kt`).
///
/// Aman pada environment non-Android, Web, maupun unit test (otomatis non-aktif
/// tanpa crash saat plugin channel belum tersedia).
class LiveAudioBridge {
  static const MethodChannel _methodChannel =
      MethodChannel('com.akubantu/live_audio');
  static const EventChannel _micEventChannel =
      EventChannel('com.akubantu/live_audio_mic');

  StreamSubscription<dynamic>? _micSubscription;
  bool _isStarted = false;

  bool get isStarted => _isStarted;

  Future<bool> start({
    bool muted = false,
    required void Function(Uint8List pcm16Chunk) onMicData,
  }) async {
    if (kIsWeb) return false;
    await stop();

    try {
      _micSubscription = _micEventChannel.receiveBroadcastStream().listen(
        (dynamic event) {
          if (event is Uint8List && event.isNotEmpty) {
            onMicData(event);
          } else if (event is List<int> && event.isNotEmpty) {
            onMicData(Uint8List.fromList(event));
          }
        },
        onError: (_) {},
      );

      final started = await _methodChannel.invokeMethod<bool>(
        'startAudioSession',
        {'muted': muted},
      );
      _isStarted = started ?? false;
      if (!_isStarted) {
        await _micSubscription?.cancel();
        _micSubscription = null;
      }
      return _isStarted;
    } on MissingPluginException {
      await _micSubscription?.cancel();
      _micSubscription = null;
      _isStarted = false;
      return false;
    } catch (_) {
      await _micSubscription?.cancel();
      _micSubscription = null;
      _isStarted = false;
      return false;
    }
  }

  Future<void> setMuted(bool muted) async {
    if (kIsWeb || !_isStarted) return;
    try {
      await _methodChannel.invokeMethod<bool>('setMuted', {'muted': muted});
    } on MissingPluginException {
      // Aman di desktop/test tanpa implementasi native audio.
    } catch (_) {
      // Abaikan error kanal audio saat sesi ditutup.
    }
  }

  Future<void> playPcmChunk(Uint8List pcm24kBytes) async {
    if (kIsWeb || !_isStarted || pcm24kBytes.isEmpty) return;
    try {
      await _methodChannel.invokeMethod<bool>(
        'playPcmChunk',
        {'bytes': pcm24kBytes},
      );
    } on MissingPluginException {
      // Aman di desktop/test tanpa implementasi native audio.
    } catch (_) {
      // Abaikan kegagalan write audio chunk tunggal.
    }
  }

  Future<void> clearPlayback() async {
    if (kIsWeb || !_isStarted) return;
    try {
      await _methodChannel.invokeMethod<bool>('clearPlayback');
    } on MissingPluginException {
      // Aman di desktop/test tanpa implementasi native audio.
    } catch (_) {
      // Abaikan kegagalan flush audio playback.
    }
  }

  Future<void> stop() async {
    final sub = _micSubscription;
    _micSubscription = null;
    await sub?.cancel();

    final wasStarted = _isStarted;
    _isStarted = false;
    if (!kIsWeb && wasStarted) {
      try {
        await _methodChannel.invokeMethod<bool>('stopAudioSession');
      } on MissingPluginException {
        // Aman di desktop/test tanpa implementasi native audio.
      } catch (_) {
        // Abaikan error cleanup saat activity ditutup.
      }
    }
  }
}
