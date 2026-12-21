import 'package:flutter/material.dart';
import 'platform_bridge_io.dart'
    if (dart.library.js_interop) 'platform_bridge_web.dart' as impl;

String? readWebStoredValue(String key) => impl.readWebStoredValue(key);

void writeWebStoredValue(String key, String value) =>
    impl.writeWebStoredValue(key, value);

Future<bool> openWebDialer(String number) => impl.openWebDialer(number);

Widget? buildLocalFileImage(String path) => impl.buildLocalFileImage(path);

Future<void> deleteLocalFileIfExists(String? path) =>
    impl.deleteLocalFileIfExists(path);

Future<void> cleanupTempImageFiles() => impl.cleanupTempImageFiles();
