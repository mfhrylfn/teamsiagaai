import 'dart:io';
import 'package:flutter/material.dart';

Widget? buildCapturedFileImage(String path) {
  final file = File(path);
  if (!file.existsSync()) return null;
  return Image.file(
    file,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}
