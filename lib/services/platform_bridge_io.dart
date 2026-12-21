import 'dart:io';
import 'package:flutter/material.dart';

String? readWebStoredValue(String key) => null;

void writeWebStoredValue(String key, String value) {}

Future<bool> openWebDialer(String number) async => false;

Widget? buildLocalFileImage(String path) {
  final file = File(path);
  if (!file.existsSync()) return null;
  return Image.file(
    file,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}

Future<void> deleteLocalFileIfExists(String? path) async {
  if (path == null || path.trim().isEmpty) return;
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}

Future<void> cleanupTempImageFiles() async {
  try {
    final dir = Directory.systemTemp;
    if (!await dir.exists()) return;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.isNotEmpty
          ? entity.uri.pathSegments.last.toLowerCase()
          : '';
      if ((name.startsWith('cap') || name.startsWith('camera')) &&
          (name.endsWith('.jpg') || name.endsWith('.jpeg'))) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  } catch (_) {}
}
