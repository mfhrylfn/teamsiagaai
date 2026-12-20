import 'package:web/web.dart' as web;

Future<bool> openPlatformDialer(String number) async {
  try {
    web.window.open('tel:$number', '_self');
    return true;
  } catch (_) {
    return false;
  }
}
