import 'package:flutter/material.dart';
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

Future<bool> openWebDialer(String number) async {
  try {
    web.window.open('tel:$number', '_self');
    return true;
  } catch (_) {
    return false;
  }
}

Widget? buildLocalFileImage(String path) => null;

Future<void> deleteLocalFileIfExists(String? path) async {}

Future<void> cleanupTempImageFiles() async {}
