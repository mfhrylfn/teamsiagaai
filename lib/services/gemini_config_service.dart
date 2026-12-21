import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'platform_bridge.dart' as bridge;

/// Mengelola konfigurasi dan API Key Gemini secara agnostik (Android & Web).
///
/// Urutan resolusi API key:
/// 1. Key yang disimpan pengguna di perangkat (Android SharedPreferences / Web localStorage).
/// 2. `--dart-define=GEMINI_API_KEY=...` saat build/run.
/// 3. `GEMINI_API_KEY` dari `android/local.properties` / Gradle property saat build Android.
/// 4. Cloudflare Worker proxy via `--dart-define=GEMINI_API_BASE_URL=...` (tanpa key di klien).
class GeminiConfigService {
  GeminiConfigService._();

  static final GeminiConfigService instance = GeminiConfigService._();

  static const String defaultBaseUrl =
      'https://generativelanguage.googleapis.com';
  static const String _dartDefineApiKey =
      String.fromEnvironment('GEMINI_API_KEY');
  static const String _dartDefineBaseUrl = String.fromEnvironment(
    'GEMINI_API_BASE_URL',
    defaultValue: defaultBaseUrl,
  );

  static const MethodChannel _configChannel =
      MethodChannel('com.akubantu/config');
  static const String _webStorageKey = 'aku_bantu_gemini_api_key';
  static const String _webStorageBaseUrlKey = 'aku_bantu_gemini_base_url';
  static const String _webStoragePrivacyKey = 'aku_bantu_privacy_accepted';

  /// Model ringan & cepat untuk analisis keluhan/teks cepat dan verifikasi API.
  static const String fastModel = 'gemini-3.5-flash-lite';

  /// Model akurat & stabil di AI Studio untuk OCR kemasan obat dan ringkasan pasca-live.
  static const String accurateModel = 'gemini-3.8-flash';

  /// Model Live API WebSocket (dapat dioverride lewat `--dart-define=GEMINI_LIVE_MODEL=...`).
  static const String liveModel = String.fromEnvironment(
    'GEMINI_LIVE_MODEL',
    defaultValue: 'gemini-4-live',
  );

  /// Header revisi API terbaru untuk endpoint native non-browser.
  static const String apiRevisionHeader = '2026-05-20';

  final ValueNotifier<bool> configuredNotifier = ValueNotifier<bool>(
    _dartDefineApiKey.trim().isNotEmpty ||
        (_dartDefineBaseUrl.trim().isNotEmpty &&
            _dartDefineBaseUrl.trim() != defaultBaseUrl),
  );

  String _runtimeKey = '';
  String _runtimeBaseUrl = '';
  bool _privacyAccepted = false;
  bool _initialized = false;

  bool get hasAcceptedPrivacy => _privacyAccepted;

  String get apiKey {
    if (_runtimeKey.trim().isNotEmpty) {
      return _runtimeKey.trim();
    }
    return _dartDefineApiKey.trim();
  }

  /// Menampilkan key dalam bentuk tersamar (hanya 4 karakter terakhir) untuk keamanan UI.
  String get maskedApiKey {
    final key = apiKey;
    if (key.isEmpty) return '';
    if (key.length <= 4) return '••••$key';
    return '••••${key.substring(key.length - 4)}';
  }

  String get baseUrl {
    final raw = _runtimeBaseUrl.trim().isNotEmpty
        ? _runtimeBaseUrl.trim()
        : _dartDefineBaseUrl.trim();
    final normalized = raw.isEmpty ? defaultBaseUrl : raw;
    return normalized.endsWith('/')
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
  }

  String get interactionsEndpoint => '$baseUrl/v1beta/interactions';

  bool get isUsingProxy => baseUrl != defaultBaseUrl;

  bool get hasApiKey => apiKey.isNotEmpty || isUsingProxy;

  String get keySourceLabel {
    if (_runtimeKey.trim().isNotEmpty) {
      return kIsWeb ? 'Tersimpan di Browser' : 'Tersimpan di Perangkat';
    }
    if (_dartDefineApiKey.trim().isNotEmpty) {
      return 'Build Config (--dart-define)';
    }
    if (isUsingProxy) {
      return 'Cloudflare Worker Proxy';
    }
    return 'Belum Diatur';
  }

  /// Memuat API key tersimpan dari native Android maupun Web localStorage.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (kIsWeb) {
      final storedKey = bridge.readWebStoredValue(_webStorageKey);
      if (storedKey != null && storedKey.trim().isNotEmpty) {
        _runtimeKey = storedKey.trim();
      }
      final storedBaseUrl = bridge.readWebStoredValue(_webStorageBaseUrlKey);
      if (storedBaseUrl != null && storedBaseUrl.trim().isNotEmpty) {
        _runtimeBaseUrl = storedBaseUrl.trim();
      }
      _privacyAccepted =
          bridge.readWebStoredValue(_webStoragePrivacyKey) == 'true';
    } else {
      try {
        final nativeKey =
            await _configChannel.invokeMethod<String>('getApiKey');
        if (nativeKey != null && nativeKey.trim().isNotEmpty) {
          _runtimeKey = nativeKey.trim();
        }
        final consent =
            await _configChannel.invokeMethod<bool>('getPrivacyConsent');
        _privacyAccepted = consent ?? false;
      } on MissingPluginException {
        // Aman saat berjalan di unit test / desktop non-Android.
      } catch (_) {}
    }
    configuredNotifier.value = hasApiKey;
  }

  Future<void> acceptPrivacyConsent() async {
    _privacyAccepted = true;
    if (kIsWeb) {
      bridge.writeWebStoredValue(_webStoragePrivacyKey, 'true');
    } else {
      try {
        await _configChannel.invokeMethod<bool>(
          'setPrivacyConsent',
          {'accepted': true},
        );
      } on MissingPluginException {
        // Aman di unit test / desktop non-Android.
      } catch (_) {
        // Abaikan kegagalan platform channel saat test.
      }
    }
  }

  /// Menyimpan API key secara persisten (Web localStorage / Android SharedPreferences).
  Future<void> saveApiKey(String rawKey, {String? customBaseUrl}) async {
    final cleaned = rawKey.trim();
    _runtimeKey = cleaned;

    if (customBaseUrl != null) {
      _runtimeBaseUrl = customBaseUrl.trim();
    }

    if (kIsWeb) {
      bridge.writeWebStoredValue(_webStorageKey, cleaned);
      if (customBaseUrl != null) {
        bridge.writeWebStoredValue(
          _webStorageBaseUrlKey,
          _runtimeBaseUrl,
        );
      }
    } else {
      try {
        await _configChannel.invokeMethod<bool>(
          'setApiKey',
          {'apiKey': cleaned},
        );
      } on MissingPluginException {
        // Aman di environment test / desktop.
      } catch (_) {}
    }
    configuredNotifier.value = hasApiKey;
  }

  Future<void> clearApiKey() => saveApiKey('', customBaseUrl: '');

  /// Membentuk URL WebSocket terautentikasi untuk Gemini Live API (`v1beta`).
  Uri buildLiveWebSocketUri() {
    final parsed = Uri.parse(baseUrl);
    final wsScheme = parsed.scheme == 'http' ? 'ws' : 'wss';
    return Uri(
      scheme: wsScheme,
      host: parsed.host,
      port: parsed.hasPort ? parsed.port : null,
      path:
          '${parsed.path == '/' ? '' : parsed.path}/ws/google.ai.generativelanguage.v1beta.GenerativeService.BidiGenerateContent',
      queryParameters: apiKey.isNotEmpty ? {'key': apiKey} : null,
    );
  }

  @visibleForTesting
  void resetForTest({
    String runtimeKey = '',
    String runtimeBaseUrl = '',
    bool privacyAccepted = true,
  }) {
    _runtimeKey = runtimeKey;
    _runtimeBaseUrl = runtimeBaseUrl;
    _privacyAccepted = privacyAccepted;
    _initialized = false;
    configuredNotifier.value = hasApiKey;
  }
}
