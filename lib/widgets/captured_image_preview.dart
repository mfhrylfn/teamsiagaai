import 'package:flutter/material.dart';
import '../services/platform_bridge.dart' as bridge;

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
    final child = bridge.buildLocalFileImage(imagePath);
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
