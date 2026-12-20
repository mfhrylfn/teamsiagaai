import 'package:flutter/material.dart';
import 'captured_image_preview_stub.dart'
    if (dart.library.io) 'captured_image_preview_io.dart' as impl;

/// Menampilkan thumbnail gambar hasil jepretan kamera secara aman lintas platform.
class CapturedImagePreview extends StatelessWidget {
  const CapturedImagePreview({
    super.key,
    required this.imagePath,
    this.height = 140,
  });

  final String imagePath;
  final double height;

  @override
  Widget build(BuildContext context) {
    final child = impl.buildCapturedFileImage(imagePath);
    if (child == null) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: child,
      ),
    );
  }
}
