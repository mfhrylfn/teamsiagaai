import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'emergency_dialer_stub.dart'
    if (dart.library.js_interop) 'emergency_dialer_web.dart' as web_dialer;

class EmergencyDialer {
  EmergencyDialer._();

  static const MethodChannel _channel = MethodChannel('com.akubantu/config');

  /// Membuka aplikasi telepon perangkat menuju nomor darurat (112/119/113).
  static Future<bool> dial(String number) async {
    final cleaned = number.trim();
    if (cleaned.isEmpty) return false;
    if (kIsWeb) {
      return web_dialer.openPlatformDialer(cleaned);
    }
    try {
      final launched = await _channel.invokeMethod<bool>(
        'dialNumber',
        {'number': cleaned},
      );
      return launched ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
