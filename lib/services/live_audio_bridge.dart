import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'live_audio_bridge_stub.dart'
    if (dart.library.js_interop) 'live_audio_bridge_web.dart' as web_audio;

/// Bridge audio dupleks penuh (16 kHz PCM16 mic input + 24 kHz PCM16 speaker output)
/// untuk Android (`MainActivity.kt`) dan Website (Web Audio API `live_audio_web.js`).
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
    await stop();
    if (kIsWeb) {
      _isStarted = await web_audio.startWebLiveAudio(
        muted: muted,
        onMicData: onMicData,
      );
      return _isStarted;
    }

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
    if (!_isStarted) return;
    if (kIsWeb) {
      web_audio.setWebLiveAudioMuted(muted);
      return;
    }
    try {
      await _methodChannel.invokeMethod<bool>('setMuted', {'muted': muted});
    } on MissingPluginException {
      // Aman di desktop/test tanpa implementasi native audio.
    } catch (_) {
      // Abaikan error kanal audio saat sesi ditutup.
    }
  }

  Future<void> playPcmChunk(Uint8List pcm24kBytes) async {
    if (!_isStarted || pcm24kBytes.isEmpty) return;
    if (kIsWeb) {
      web_audio.playWebLiveAudioPcm24k(pcm24kBytes);
      return;
    }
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
    if (!_isStarted) return;
    if (kIsWeb) {
      web_audio.clearWebLiveAudioPlayback();
      return;
    }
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
    if (!wasStarted) return;

    if (kIsWeb) {
      web_audio.stopWebLiveAudio();
      return;
    }
    try {
      await _methodChannel.invokeMethod<bool>('stopAudioSession');
    } on MissingPluginException {
      // Aman di desktop/test tanpa implementasi native audio.
    } catch (_) {
      // Abaikan error cleanup saat activity ditutup.
    }
  }

  /// Mengecilkan frame video (<= maxDim px) dan kompres JPEG untuk hemat bandwidth Live API.
  static Future<Uint8List> compressFrame(
    Uint8List bytes, {
    int maxDim = 768,
    int quality = 70,
  }) async {
    if (bytes.isEmpty) return bytes;
    if (kIsWeb) {
      return web_audio.compressWebImageFrame(
        bytes,
        maxDim: maxDim,
        quality: quality / 100.0,
      );
    }
    try {
      final result = await _methodChannel.invokeMethod<Uint8List>(
        'compressFrame',
        {'bytes': bytes, 'maxDim': maxDim, 'quality': quality},
      );
      if (result != null && result.isNotEmpty) {
        return result;
      }
      return bytes;
    } on MissingPluginException {
      return bytes;
    } catch (_) {
      return bytes;
    }
  }
}
