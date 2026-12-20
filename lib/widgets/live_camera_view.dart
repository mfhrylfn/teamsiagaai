import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Widget kamera langsung menggunakan plugin `camera`.
/// Aman pada perangkat/emulator/test tanpa kamera (menampilkan fallback rapi).
class LiveCameraView extends StatefulWidget {
  const LiveCameraView({
    super.key,
    this.lensDirection = CameraLensDirection.back,
    this.resolutionPreset = ResolutionPreset.medium,
    this.flashOn = false,
    this.enableAudio = false,
    this.fallbackLabel = 'Mengaktifkan kamera...',
    this.onControllerReady,
  });

  final CameraLensDirection lensDirection;
  final ResolutionPreset resolutionPreset;
  final bool flashOn;
  final bool enableAudio;
  final String fallbackLabel;
  final ValueChanged<CameraController?>? onControllerReady;

  @override
  State<LiveCameraView> createState() => LiveCameraViewState();
}

class LiveCameraViewState extends State<LiveCameraView>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  bool _isInitializing = true;
  String? _errorMessage;

  CameraController? get controller => _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void didUpdateWidget(covariant LiveCameraView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lensDirection != widget.lensDirection ||
        oldWidget.resolutionPreset != widget.resolutionPreset) {
      _initCamera();
    } else if (oldWidget.flashOn != widget.flashOn) {
      _applyFlash(widget.flashOn);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final current = _controller;
    if (current == null || !current.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _disposeController();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _disposeController() async {
    final old = _controller;
    _controller = null;
    widget.onControllerReady?.call(null);
    if (old != null) {
      try {
        await old.dispose();
      } catch (_) {}
    }
  }

  Future<void> _applyFlash(bool on) async {
    final current = _controller;
    if (current == null || !current.value.isInitialized) return;
    try {
      await current.setFlashMode(on ? FlashMode.torch : FlashMode.off);
    } catch (_) {}
  }

  Future<XFile?> takePicture() async {
    final current = _controller;
    if (current == null || !current.value.isInitialized) return null;
    try {
      return await current.takePicture();
    } catch (_) {
      return null;
    }
  }

  Future<void> _initCamera() async {
    if (mounted) {
      setState(() {
        _isInitializing = true;
        _errorMessage = null;
      });
    }

    await _disposeController();

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Kamera tidak terdeteksi di perangkat ini.';
        });
        return;
      }

      CameraDescription selected = _cameras.first;
      for (final cam in _cameras) {
        if (cam.lensDirection == widget.lensDirection) {
          selected = cam;
          break;
        }
      }

      final nextController = CameraController(
        selected,
        widget.resolutionPreset,
        enableAudio: widget.enableAudio,
      );

      await nextController.initialize();
      if (!mounted) {
        await nextController.dispose();
        return;
      }

      _controller = nextController;
      await _applyFlash(widget.flashOn);
      widget.onControllerReady?.call(nextController);
      setState(() {
        _isInitializing = false;
        _errorMessage = null;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = e.code == 'CameraAccessDenied'
            ? 'Izin kamera ditolak. Aktifkan izin kamera di pengaturan.'
            : 'Kamera belum dapat diakses (${e.code}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Mode pratinjau: kamera perangkat tidak tersedia.';
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = _controller;

    if (!_isInitializing && current != null && current.value.isInitialized) {
      return SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: current.value.previewSize?.height ?? 1080,
            height: current.value.previewSize?.width ?? 1920,
            child: CameraPreview(current),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0369A1), Color(0xFF075985), Color(0xFF0C4A6E)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isInitializing) ...[
                const CircularProgressIndicator(
                  color: AppColors.pureWhite,
                  strokeWidth: 3,
                ),
                const SizedBox(height: 12),
                Text(
                  widget.fallbackLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.pureWhite,
                  ),
                ),
              ] else ...[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.videocam_off_rounded,
                    color: AppColors.pureWhite,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _errorMessage ?? 'Kamera belum aktif.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.pureWhite,
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: _initCamera,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    backgroundColor: AppColors.pureWhite,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text(
                    'Aktifkan Ulang',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
