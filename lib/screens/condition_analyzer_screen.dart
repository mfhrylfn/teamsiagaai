import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../models/first_aid_data.dart';
import '../theme/app_theme.dart';
import '../widgets/live_camera_view.dart';
import '../widgets/organic_waves.dart';
import 'triage_result_screen.dart';

/// Layar Analisis Luka / Kondisi dengan 2 mode:
/// - Tab 0: Kamera Langsung (nyalakan kamera & ambil foto)
/// - Tab 1: Input Teks (ketik keluhan / gejala untuk dianalisis)
class ConditionAnalyzerScreen extends StatefulWidget {
  const ConditionAnalyzerScreen({
    super.key,
    this.initialTab = 0,
  });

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
  String? _capturedPath;

  static const List<String> _quickPrompts = [
    'Tangan terkena air panas melepuh',
    'Jari teriris pisau berdarah',
    'Tersedak makanan sulit bicara',
    'Pingsan tapi masih bernapas',
    'Nyeri dada & sesak napas',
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

  Future<void> _captureAndAnalyze() async {
    if (_isCapturing) return;
    setState(() => _isCapturing = true);
    final file = await _cameraKey.currentState?.takePicture();
    if (!mounted) return;
    setState(() {
      _isCapturing = false;
      _capturedPath = file?.path;
    });

    final text = _symptomController.text.trim();
    final scenario = text.isNotEmpty
        ? FirstAidRepository.analyzeConditionText(
            text,
            capturedImagePath: _capturedPath,
          )
        : FirstAidRepository.defaultBurnScenario.copyWith(
            capturedImagePath: _capturedPath,
            summary: _capturedPath != null
                ? 'Foto berhasil diambil dari kamera. ${FirstAidRepository.defaultBurnScenario.summary}'
                : FirstAidRepository.defaultBurnScenario.summary,
          );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TriageResultScreen(scenario: scenario),
      ),
    );
  }

  void _analyzeText() {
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

    final scenario = FirstAidRepository.analyzeConditionText(
      text,
      capturedImagePath: _capturedPath,
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TriageResultScreen(scenario: scenario),
      ),
    );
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
              color: AppColors.primaryBlue,
              child: CustomPaint(
                painter: const OrganicHeaderDecorationPainter(),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    topPadding + 10,
                    20,
                    38,
                  ),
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
                                color: AppColors.primaryBlue,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Analisis Luka / Kondisi',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 19.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.pureWhite,
                                  ),
                                ),
                                Text(
                                  'Gunakan kamera langsung atau ketik gejala',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFFE0F2FE),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Toggle Mode: Kamera | Input Teks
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
                                label: 'Input Teks',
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

          // Konten Mode Aktif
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
                    fallbackLabel: 'Menyalakan kamera foto luka...',
                  ),
                  // Bingkai bidik halus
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
                  // Kontrol flash & flip di pojok kanan atas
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
                  // Label panduan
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
                        color: AppColors.primaryBlue.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Arahkan kamera ke luka atau area gejala',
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
        // Panel Bawah: catatan opsional + tombol ambil foto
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
                color: AppColors.primaryBlue.withValues(alpha: 0.08),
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
                  hintText: 'Catatan tambahan opsional (mis: kena air panas)',
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.tertiaryText,
                  ),
                  prefixIcon: const Icon(
                    Icons.notes_rounded,
                    color: AppColors.primaryBlue,
                  ),
                  filled: true,
                  fillColor: AppColors.skyMist,
                  border: OutlineInputBorder(
                    borderRadius: AppSpacing.asymA,
                    borderSide: BorderSide(
                      color: AppColors.primaryBlue.withValues(alpha: 0.25),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppSpacing.asymA,
                    borderSide: BorderSide(
                      color: AppColors.primaryBlue.withValues(alpha: 0.25),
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
                    backgroundColor: AppColors.primaryBlue,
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
                        ? 'Memproses Foto...'
                        : 'Ambil Foto & Analisis',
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
                color: AppColors.primaryBlue.withValues(alpha: 0.22),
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
                  'Tulis gejala, penyebab luka, dan kondisi kesadaran korban untuk mendapatkan langkah pertolongan pertama.',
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
                    hintText:
                        'Contoh: Tangan kanan tersiram air panas 10 menit lalu, muncul kemerahan dan lepuhan kecil...',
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
                        color: AppColors.primaryBlue,
                        width: 1.2,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: BorderSide(
                        color: AppColors.primaryBlue.withValues(alpha: 0.28),
                      ),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: BorderSide(
                        color: AppColors.primaryBlue,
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
                    color: AppColors.primaryBlue,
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
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      backgroundColor: AppColors.skyMist,
                      side: BorderSide(
                        color: AppColors.primaryBlue.withValues(alpha: 0.30),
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
                    onPressed: _analyzeText,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: AppColors.pureWhite,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppSpacing.asymA,
                      ),
                    ),
                    icon: const Icon(Icons.analytics_rounded, size: 22),
                    label: const Text(
                      'Analisis Kondisi Sekarang',
                      style: TextStyle(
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
              color: active ? AppColors.primaryBlue : AppColors.pureWhite,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: active ? AppColors.primaryBlue : AppColors.pureWhite,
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
      color: active
          ? AppColors.primaryBlue
          : Colors.black.withValues(alpha: 0.45),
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
