import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../services/gemini_api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/gemini_settings_sheet.dart';
import '../widgets/live_camera_view.dart';
import '../widgets/organic_waves.dart';
import 'triage_result_screen.dart';

/// Layar Analisis Luka / Kondisi dengan 2 mode real-time Gemini AI:
/// - Tab 0: Kamera Langsung
/// - Tab 1: Ketik Keluhan
class ConditionAnalyzerScreen extends StatefulWidget {
  const ConditionAnalyzerScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<ConditionAnalyzerScreen> createState() =>
      _ConditionAnalyzerScreenState();
}

class _ConditionAnalyzerScreenState extends State<ConditionAnalyzerScreen> {
  final GlobalKey<LiveCameraViewState> _cameraKey =
      GlobalKey<LiveCameraViewState>();
  final TextEditingController _symptomController = TextEditingController();
  late int _activeTab;
  bool _isFrontCamera = false;
  bool _flashOn = false;
  bool _isCapturing = false;
  bool _isAnalyzingText = false;
  String? _capturedPath;

  static const List<String> _quickPrompts = [
    'Tangan kena air panas dan kulit melepuh',
    'Jari teriris pisau dan berdarah',
    'Tersedak makanan susah bicara',
    'Pingsan tapi masih bernapas',
    'Dada terasa nyeri dan sesak napas',
  ];

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
  }

  @override
  void dispose() {
    _symptomController.dispose();
    super.dispose();
  }

  void _showApiError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.emergencyRed,
        content: Text(message),
        action: SnackBarAction(
          label: 'Atur Key',
          textColor: Colors.white,
          onPressed: () => showGeminiSettingsSheet(context),
        ),
      ),
    );
  }

  Future<void> _captureAndAnalyze() async {
    if (_isCapturing || _isAnalyzingText) return;
    if (!GeminiApiService.instance.isConfigured) {
      _showApiError('Atur Gemini API Key dulu untuk analisis foto langsung.');
      return;
    }

    setState(() => _isCapturing = true);
    final file = await _cameraKey.currentState?.takePicture();
    if (!mounted) return;
    _capturedPath = file?.path;

    Uint8List? imageBytes;
    if (file != null) {
      try {
        imageBytes = await file.readAsBytes();
      } catch (_) {}
    }

    final text = _symptomController.text.trim();
    if ((imageBytes == null || imageBytes.isEmpty) && text.isEmpty) {
      setState(() => _isCapturing = false);
      _showApiError(
        'Kamera belum berhasil mengambil foto. Coba ulangi atau ketik keluhan di kolom catatan.',
      );
      return;
    }

    try {
      final mimeType = imageBytes != null
          ? GeminiApiService.detectImageMimeType(
              imageBytes,
              fallback: file?.mimeType,
            )
          : 'image/jpeg';
      final scenario = await GeminiApiService.instance.analyzeCondition(
        text: text,
        imageBytes: imageBytes,
        mimeType: mimeType,
        capturedImagePath: _capturedPath,
      );
      if (!mounted) return;
      setState(() => _isCapturing = false);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TriageResultScreen(scenario: scenario),
        ),
      );
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() => _isCapturing = false);
      _showApiError(e.displayMessage);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCapturing = false);
      _showApiError('Gagal menghubungi Gemini AI: $e');
    }
  }

  Future<void> _analyzeText() async {
    if (_isAnalyzingText || _isCapturing) return;
    final text = _symptomController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.primaryBlue,
          content: Text('Ketik kondisi atau keluhan terlebih dahulu.'),
        ),
      );
      return;
    }

    if (!GeminiApiService.instance.isConfigured) {
      _showApiError(
        'Atur Gemini API Key dulu agar AI bisa menganalisis keluhan.',
      );
      return;
    }

    setState(() => _isAnalyzingText = true);
    try {
      final scenario = await GeminiApiService.instance.analyzeCondition(
        text: text,
        capturedImagePath: _capturedPath,
      );
      if (!mounted) return;
      setState(() => _isAnalyzingText = false);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TriageResultScreen(scenario: scenario),
        ),
      );
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzingText = false);
      _showApiError(e.displayMessage);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzingText = false);
      _showApiError('Gagal menghubungi Gemini AI: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: Column(
        children: [
          // Header Wave Solid Biru
          ClipPath(
            clipper: const HeaderWaveClipper(waveDepth: 26),
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: AppColors.headerGradient,
              ),
              child: CustomPaint(
                painter: const OrganicHeaderDecorationPainter(),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, topPadding + 10, 20, 38),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: const BoxDecoration(
                                color: AppColors.pureWhite,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(7),
                                  bottomLeft: Radius.circular(7),
                                  bottomRight: Radius.circular(16),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: AppColors.deepBlue,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Cek Luka / Kondisi',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 19.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.pureWhite,
                                  ),
                                ),
                                Text(
                                  GeminiApiService.instance.isConfigured
                                      ? 'Gemini AI Aktif • Foto & Teks'
                                      : 'Butuh API Key • Foto & Teks',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.iceBlue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () =>
                                showGeminiSettingsSheet(context).then((_) {
                                  if (mounted) setState(() {});
                                }),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.pureWhite,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: AppSpacing.asymA,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ModeTabButton(
                                icon: Icons.camera_alt_rounded,
                                label: 'Foto Kamera',
                                active: _activeTab == 0,
                                onTap: () => setState(() => _activeTab = 0),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _ModeTabButton(
                                icon: Icons.edit_note_rounded,
                                label: 'Ketik Keluhan',
                                active: _activeTab == 1,
                                onTap: () => setState(() => _activeTab = 1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Expanded(
            child: _activeTab == 0
                ? _buildCameraMode(bottomPadding)
                : _buildTextMode(bottomPadding),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraMode(double bottomPadding) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            child: ClipRRect(
              borderRadius: AppSpacing.asymPanel,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  LiveCameraView(
                    key: _cameraKey,
                    lensDirection: _isFrontCamera
                        ? CameraLensDirection.front
                        : CameraLensDirection.back,
                    flashOn: _flashOn,
                    fallbackLabel: 'Menyalakan kamera...',
                  ),
                  Center(
                    child: IgnorePointer(
                      child: SizedBox(
                        width: 220,
                        height: 220,
                        child: CustomPaint(
                          painter: const ScanningBracketsPainter(
                            color: AppColors.pureWhite,
                            strokeWidth: 4,
                            cornerLength: 28,
                            cornerRadius: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Column(
                      children: [
                        _MiniCameraIconButton(
                          icon: _flashOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          active: _flashOn,
                          onTap: () => setState(() => _flashOn = !_flashOn),
                        ),
                        const SizedBox(height: 8),
                        _MiniCameraIconButton(
                          icon: Icons.flip_camera_ios_rounded,
                          active: false,
                          onTap: () =>
                              setState(() => _isFrontCamera = !_isFrontCamera),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.deepBlue.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Arahkan kamera ke bagian yang luka atau sakit',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.pureWhite,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            18,
            10,
            18,
            bottomPadding > 0 ? bottomPadding + 10 : 16,
          ),
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            boxShadow: [
              BoxShadow(
                color: AppColors.cyanBlue.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _symptomController,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryText,
                ),
                decoration: InputDecoration(
                  hintText: 'Tambahan cerita opsional (mis: kena air panas)',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.tertiaryText,
                  ),
                  prefixIcon: const Icon(
                    Icons.notes_rounded,
                    color: AppColors.cyanBlue,
                  ),
                  filled: true,
                  fillColor: AppColors.skyMist,
                  border: OutlineInputBorder(
                    borderRadius: AppSpacing.asymA,
                    borderSide: BorderSide(
                      color: AppColors.cyanBlue.withValues(alpha: 0.25),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppSpacing.asymA,
                    borderSide: BorderSide(
                      color: AppColors.cyanBlue.withValues(alpha: 0.25),
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: AppSpacing.minTouchTarget,
                child: ElevatedButton.icon(
                  onPressed: _isCapturing ? null : _captureAndAnalyze,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.deepBlue,
                    foregroundColor: AppColors.pureWhite,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.asymA,
                    ),
                  ),
                  icon: _isCapturing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: AppColors.pureWhite,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(Icons.camera_rounded, size: 22),
                  label: Text(
                    _isCapturing
                        ? 'Menganalisis Foto...'
                        : 'Ambil Foto & Cek AI',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextMode(double bottomPadding) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        12,
        AppSpacing.screenPadding,
        bottomPadding > 0 ? bottomPadding + 20 : 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: AppSpacing.asymPanel,
              boxShadow: AppShadows.softCard,
              border: Border.all(
                color: AppColors.cyanBlue.withValues(alpha: 0.24),
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ceritakan Luka atau Kondisi',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tulis apa yang terjadi dan kondisi korban sekarang supaya Aku Bantu bisa langsung kasih langkah pertolongan pertama.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.secondaryText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _symptomController,
                  maxLines: 5,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                    height: 1.45,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Tangan kanan tersiram air panas 10 menit lalu, kulit merah dan mulai melepuh...',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: AppColors.tertiaryText,
                      fontWeight: FontWeight.w400,
                    ),
                    filled: true,
                    fillColor: AppColors.skyMist,
                    border: OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: const BorderSide(
                        color: AppColors.cyanBlue,
                        width: 1.2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: BorderSide(
                        color: AppColors.cyanBlue.withValues(alpha: 0.28),
                      ),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: BorderSide(
                        color: AppColors.cyanBlue,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Contoh Cepat:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepBlue,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickPrompts.map((prompt) {
                    return ActionChip(
                      label: Text(
                        prompt,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepBlue,
                        ),
                      ),
                      backgroundColor: AppColors.skyMist,
                      side: BorderSide(
                        color: AppColors.cyanBlue.withValues(alpha: 0.30),
                      ),
                      onPressed: () {
                        setState(() {
                          _symptomController.text = prompt;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: AppSpacing.minTouchTarget,
                  child: ElevatedButton.icon(
                    onPressed: _isAnalyzingText ? null : _analyzeText,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.deepBlue,
                      foregroundColor: AppColors.pureWhite,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppSpacing.asymA,
                      ),
                    ),
                    icon: _isAnalyzingText
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: AppColors.pureWhite,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Icon(Icons.analytics_rounded, size: 22),
                    label: Text(
                      _isAnalyzingText
                          ? 'Menganalisis Gemini AI...'
                          : 'Analisis Kondisi Sekarang',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => showEmergencyCallSheet(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.emergencyRed,
                side: const BorderSide(
                  color: AppColors.emergencyRed,
                  width: 1.6,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.asymB,
                ),
              ),
              icon: const Icon(Icons.phone_in_talk_rounded, size: 20),
              label: const Text(
                'Darurat? Panggil 112',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.pureWhite : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? AppColors.deepBlue : AppColors.pureWhite,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: active ? AppColors.deepBlue : AppColors.pureWhite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniCameraIconButton extends StatelessWidget {
  const _MiniCameraIconButton({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AppColors.cyanBlue : Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: AppColors.pureWhite, size: 20),
        ),
      ),
    );
  }
}
