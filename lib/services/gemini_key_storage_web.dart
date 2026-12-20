import 'package:web/web.dart' as web;

String? readWebStoredValue(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (_) {
    return null;
  }
}

void writeWebStoredValue(String key, String value) {
  try {
    if (value.isEmpty) {
      web.window.localStorage.removeItem(key);
    } else {
      web.window.localStorage.setItem(key, value);
    }
  } catch (_) {}
}
