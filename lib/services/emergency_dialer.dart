import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'platform_bridge.dart' as bridge;

class EmergencyDialer {
  EmergencyDialer._();

  static const MethodChannel _channel = MethodChannel('com.akubantu/config');

  /// Membuka aplikasi telepon perangkat menuju nomor darurat (112/119/113).
  static Future<bool> dial(String number) async {
    final cleaned = number.trim();
    if (cleaned.isEmpty) return false;
    if (kIsWeb) {
      return bridge.openWebDialer(cleaned);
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
