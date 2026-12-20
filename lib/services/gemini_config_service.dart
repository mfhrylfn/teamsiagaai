import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'gemini_key_storage_stub.dart'
    if (dart.library.js_interop) 'gemini_key_storage_web.dart'
    as web_storage;

/// Mengelola konfigurasi dan API Key Gemini secara agnostik (Android & Web).
///
/// Urutan resolusi API key:
/// 1. Key yang disimpan pengguna di perangkat (Android SharedPreferences / Web localStorage).
/// 2. `--dart-define=GEMINI_API_KEY=...` saat build/run.
/// 3. `GEMINI_API_KEY` dari `android/local.properties` / Gradle property saat build Android.
class GeminiConfigService {
  GeminiConfigService._();

  static final GeminiConfigService instance = GeminiConfigService._();

  static const String _dartDefineApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
  );
  static const String _dartDefineBaseUrl = String.fromEnvironment(
    'GEMINI_API_BASE_URL',
    defaultValue: 'https://generativelanguage.googleapis.com',
  );

  static const MethodChannel _configChannel = MethodChannel(
    'com.akubantu/config',
  );
  static const String _webStorageKey = 'aku_bantu_gemini_api_key';
  static const String _webStorageBaseUrlKey = 'aku_bantu_gemini_base_url';

  /// Model ringan & cepat untuk analisis keluhan/teks cepat dan verifikasi API.
  static const String fastModel = 'gemini-3.5-flash-lite';

  /// Model cadangan untuk permintaan teks terstruktur.
  static const String accurateModel = 'gemini-3.8-flash';

  /// Model default Interactions API (dipertahankan untuk kompatibilitas referensi).
  static const String interactionModel = fastModel;

  /// Model Live API WebSocket untuk panggilan suara & video dua arah real-time.
  static const String liveModel = 'gemini-4-live';

  /// Header revisi API terbaru untuk endpoint native non-browser.
  static const String apiRevisionHeader = '2026-05-20';

  final ValueNotifier<bool> configuredNotifier = ValueNotifier<bool>(
    _dartDefineApiKey.trim().isNotEmpty,
  );

  String _runtimeKey = '';
  String _runtimeBaseUrl = '';
  bool _initialized = false;

  String get apiKey {
    if (_runtimeKey.trim().isNotEmpty) {
      return _runtimeKey.trim();
    }
    return _dartDefineApiKey.trim();
  }

  String get baseUrl {
    final raw = _runtimeBaseUrl.trim().isNotEmpty
        ? _runtimeBaseUrl.trim()
        : _dartDefineBaseUrl.trim();
    final normalized = raw.isEmpty
        ? 'https://generativelanguage.googleapis.com'
        : raw;
    return normalized.endsWith('/')
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
  }

  String get interactionsEndpoint => '$baseUrl/v1beta/interactions';

  bool get hasApiKey => apiKey.isNotEmpty;

  String get keySourceLabel {
    if (_runtimeKey.trim().isNotEmpty) {
      return kIsWeb ? 'Tersimpan di Browser' : 'Tersimpan di Perangkat';
    }
    if (_dartDefineApiKey.trim().isNotEmpty) {
      return 'Build Config (--dart-define)';
    }
    return 'Belum Diatur';
  }

  /// Memuat API key tersimpan dari native Android maupun Web localStorage.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (kIsWeb) {
      final storedKey = web_storage.readWebStoredValue(_webStorageKey);
      if (storedKey != null && storedKey.trim().isNotEmpty) {
        _runtimeKey = storedKey.trim();
      }
      final storedBaseUrl = web_storage.readWebStoredValue(
        _webStorageBaseUrlKey,
      );
      if (storedBaseUrl != null && storedBaseUrl.trim().isNotEmpty) {
        _runtimeBaseUrl = storedBaseUrl.trim();
      }
    } else {
      try {
        final nativeKey = await _configChannel.invokeMethod<String>(
          'getApiKey',
        );
        if (nativeKey != null && nativeKey.trim().isNotEmpty) {
          _runtimeKey = nativeKey.trim();
        }
      } on MissingPluginException {
        // Aman saat berjalan di unit test / desktop non-Android.
      } catch (_) {}
    }
    configuredNotifier.value = hasApiKey;
  }

  /// Menyimpan API key secara persisten (Web localStorage / Android SharedPreferences).
  Future<void> saveApiKey(String rawKey, {String? customBaseUrl}) async {
    final cleaned = rawKey.trim();
    _runtimeKey = cleaned;

    if (customBaseUrl != null) {
      _runtimeBaseUrl = customBaseUrl.trim();
    }

    if (kIsWeb) {
      web_storage.writeWebStoredValue(_webStorageKey, cleaned);
      if (customBaseUrl != null) {
        web_storage.writeWebStoredValue(_webStorageBaseUrlKey, _runtimeBaseUrl);
      }
    } else {
      try {
        await _configChannel.invokeMethod<bool>('setApiKey', {
          'apiKey': cleaned,
        });
      } on MissingPluginException {
        // Aman di environment test / desktop.
      } catch (_) {}
    }
    configuredNotifier.value = hasApiKey;
  }

  Future<void> clearApiKey() => saveApiKey('');

  /// Membentuk URL WebSocket terautentikasi untuk Gemini Live API (`v1beta`).
  Uri buildLiveWebSocketUri() {
    final parsed = Uri.parse(baseUrl);
    final wsScheme = parsed.scheme == 'http' ? 'ws' : 'wss';
    final wsOrigin = Uri(
      scheme: wsScheme,
      host: parsed.host,
      port: parsed.hasPort ? parsed.port : null,
      path:
          '${parsed.path == '/' ? '' : parsed.path}/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent',
      queryParameters: {'key': apiKey},
    );
    return wsOrigin;
  }

  @visibleForTesting
  void resetForTest({String runtimeKey = '', String runtimeBaseUrl = ''}) {
    _runtimeKey = runtimeKey;
    _runtimeBaseUrl = runtimeBaseUrl;
    _initialized = false;
    configuredNotifier.value = hasApiKey;
  }
}
