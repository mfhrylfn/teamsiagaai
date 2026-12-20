import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../models/first_aid_data.dart';
import '../services/gemini_api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/gemini_settings_sheet.dart';
import '../widgets/live_camera_view.dart';
import '../widgets/organic_waves.dart';

/// Layar Cek Obat (OCR) yang menampilkan kamera bersih saat memindai.
/// Hasil pembacaan obat baru muncul setelah proses scan / pencarian AI selesai.
class MedicineOcrScreen extends StatefulWidget {
  const MedicineOcrScreen({
    super.key,
    this.focusTextInput = false,
  });

  final bool focusTextInput;

  @override
  State<MedicineOcrScreen> createState() => _MedicineOcrScreenState();
}

class _MedicineOcrScreenState extends State<MedicineOcrScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<LiveCameraViewState> _cameraKey =
      GlobalKey<LiveCameraViewState>();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  MedicineInfo? _lastResult;
  bool _flashOn = false;
  bool _isScanning = false;
  bool _isAnalyzingText = false;
  bool _showTextSearch = false;
  late final AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _showTextSearch = widget.focusTextInput;
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    if (widget.focusTextInput) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _showError(String message) {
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

  Future<void> _scanWithCamera() async {
    if (_isScanning || _isAnalyzingText) return;
    if (!GeminiApiService.instance.isConfigured) {
      _showError('Atur Gemini API Key dulu untuk memindai kemasan obat.');
      return;
    }

    setState(() => _isScanning = true);
    final photo = await _cameraKey.currentState?.takePicture();
    if (!mounted) return;

    Uint8List? imageBytes;
    if (photo != null) {
      try {
        imageBytes = await photo.readAsBytes();
      } catch (_) {}
    }

    final query = _searchController.text.trim();
    if ((imageBytes == null || imageBytes.isEmpty) && query.isEmpty) {
      setState(() => _isScanning = false);
      _showError(
        'Kamera belum berhasil memotret kemasan obat. Coba lagi atau ketik nama obat.',
      );
      return;
    }

    try {
      final mimeType = imageBytes != null
          ? GeminiApiService.detectImageMimeType(
              imageBytes,
              fallback: photo?.mimeType,
            )
          : 'image/jpeg';
      final aiMedicine = await GeminiApiService.instance.analyzeMedicine(
        imageBytes: imageBytes,
        mimeType: mimeType,
        query: query,
      );
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _lastResult = aiMedicine;
      });
      await _showMedicineResultSheet(aiMedicine);
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      _showError(e.displayMessage);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      _showError('Gagal membaca kemasan obat: $e');
    }
  }

  Future<void> _searchMedicine(String rawQuery) async {
    final q = rawQuery.trim();
    if (q.isEmpty || _isAnalyzingText || _isScanning) return;

    if (!GeminiApiService.instance.isConfigured) {
      _showError('Atur Gemini API Key dulu untuk mencari informasi obat.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isAnalyzingText = true);
    try {
      final aiMedicine = await GeminiApiService.instance.analyzeMedicine(
        query: q,
      );
      if (!mounted) return;
      setState(() {
        _isAnalyzingText = false;
        _lastResult = aiMedicine;
      });
      await _showMedicineResultSheet(aiMedicine);
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzingText = false);
      _showError(e.displayMessage);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzingText = false);
      _showError('Gagal memeriksa obat: $e');
    }
  }

  Future<void> _showMedicineResultSheet(MedicineInfo medicine) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.48,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.pureWhite,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(18),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.softDivider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      medicine.name,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.primaryText,
                                        letterSpacing: -0.4,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      medicine.subtitle,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.skyMist,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.cyanBlue.withValues(
                                      alpha: 0.30,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  medicine.confidence,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.deepBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: medicine.categoryColor,
                              borderRadius: AppSpacing.asymA,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: AppColors.pureWhite,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    medicine.categoryLabel,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.pureWhite,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          _InfoSectionCard(
                            icon: Icons.medical_information_rounded,
                            iconColor: AppColors.pureWhite,
                            iconBg: AppColors.cyanBlue,
                            title: 'Kegunaan Utama',
                            content: medicine.indication,
                            backgroundColor: AppColors.iceBlue.withValues(
                              alpha: 0.50,
                            ),
                            borderColor: AppColors.cyanBlue.withValues(
                              alpha: 0.25,
                            ),
                            borderRadius: AppSpacing.asymA,
                          ),
                          const SizedBox(height: 10),

                          _InfoSectionCard(
                            icon: Icons.schedule_rounded,
                            iconColor: AppColors.pureWhite,
                            iconBg: AppColors.safeGreen,
                            title: 'Aturan Pakai Umum',
                            content: medicine.dosage,
                            backgroundColor: AppColors.safeTint,
                            borderColor: AppColors.safeGreen.withValues(
                              alpha: 0.26,
                            ),
                            borderRadius: AppSpacing.asymB,
                          ),
                          const SizedBox(height: 10),

                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.cautionTint,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.cautionBorder,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(17),
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      width: 5,
                                      color: AppColors.cautionAmber,
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Row(
                                              children: [
                                                Icon(
                                                  Icons.warning_amber_rounded,
                                                  color: AppColors.cautionAmber,
                                                  size: 19,
                                                ),
                                                SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    'Perhatian & Efek Samping',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: Color(0xFF92400E),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              medicine.warning,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF78350F),
                                                height: 1.4,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Efek samping: ${medicine.sideEffects}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFF92400E),
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lightSlateBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.softDivider),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 16,
                                  color: AppColors.tertiaryText,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Aku bantu, tapi aku bukan pengganti tenaga medis profesional. Pastikan lagi ke apoteker/dokter ya.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.deepBlue,
                                foregroundColor: AppColors.pureWhite,
                                elevation: 0,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppSpacing.asymA,
                                ),
                              ),
                              icon: const Icon(Icons.qr_code_scanner_rounded),
                              label: const Text(
                                'Pindai Obat Lain',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isBusy = _isScanning || _isAnalyzingText;

    return Scaffold(
      backgroundColor: const Color(0xFF042238),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Kamera Penuh Tanpa Overlay Hasil yang Menghalangi
          LiveCameraView(
            key: _cameraKey,
            lensDirection: CameraLensDirection.back,
            resolutionPreset: ResolutionPreset.high,
            flashOn: _flashOn,
            fallbackLabel: 'Menyalakan kamera pemindai obat...',
          ),

          // Vignette tipis agar tombol & sudut pemindai jelas terbaca
          IgnorePointer(
            child: Container(
              color: const Color(0xFF042238).withValues(alpha: 0.22),
            ),
          ),

          // 2. Sudut Pemindai Hijau di Tengah Layar (bersih dari teks hasil)
          Center(
            child: IgnorePointer(
              child: SizedBox(
                width: 268,
                height: 158,
                child: CustomPaint(
                  painter: const ScanningBracketsPainter(
                    color: AppColors.safeGreenBright,
                    strokeWidth: 4.5,
                    cornerLength: 32,
                    cornerRadius: 18,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        AnimatedBuilder(
                          animation: _scanController,
                          builder: (context, _) {
                            return Positioned(
                              top: 12 + _scanController.value * 130,
                              left: 12,
                              right: 12,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      AppColors.safeGreenBright,
                                      Colors.white,
                                      AppColors.safeGreenBright,
                                      Colors.transparent,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.safeGreenBright
                                          .withValues(alpha: 0.75),
                                      blurRadius: 10,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Top Bar Minimalis
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => showGeminiSettingsSheet(context).then((_) {
                    if (mounted) setState(() {});
                  }),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.48),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.safeGreenBright.withValues(
                          alpha: 0.65,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.document_scanner_rounded,
                          color: Color(0xFF4ADE80),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Cek Obat (OCR)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        if (GeminiApiService.instance.isConfigured) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.auto_awesome_rounded,
                            color: Color(0xFF4ADE80),
                            size: 13,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _flashOn = !_flashOn),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _flashOn
                          ? AppColors.safeGreenBright
                          : Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Icon(
                      _flashOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      color: _flashOn ? AppColors.primaryText : Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. Bar Kontrol Ringkas di Bagian Bawah (Kamera Tetap Lega)
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomPadding > 0 ? bottomPadding + 12 : 18,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isBusy)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.deepBlue.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            color: AppColors.pureWhite,
                            strokeWidth: 2.2,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'AI sedang membaca info obat...',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.pureWhite,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_showTextSearch)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.pureWhite.withValues(alpha: 0.96),
                      borderRadius: AppSpacing.asymPanel,
                      boxShadow: AppShadows.softCard,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            textInputAction: TextInputAction.search,
                            onSubmitted: _searchMedicine,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryText,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ketik nama obat (mis: Paracetamol)',
                              hintStyle: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.tertiaryText,
                              ),
                              prefixIcon: const Icon(
                                Icons.medication_rounded,
                                color: AppColors.cyanBlue,
                              ),
                              filled: true,
                              fillColor: AppColors.skyMist,
                              border: OutlineInputBorder(
                                borderRadius: AppSpacing.asymA,
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            onPressed: isBusy
                                ? null
                                : () => _searchMedicine(_searchController.text),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.deepBlue,
                              foregroundColor: AppColors.pureWhite,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.asymB,
                              ),
                            ),
                            child: const Text(
                              'Cek',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF042238).withValues(alpha: 0.84),
                    borderRadius: AppSpacing.asymPanel,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: isBusy ? null : _scanWithCamera,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.cyanBlue,
                              foregroundColor: AppColors.pureWhite,
                              elevation: 0,
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.asymA,
                              ),
                            ),
                            icon: const Icon(Icons.camera_rounded, size: 20),
                            label: const Text(
                              'Pindai Kemasan',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setState(() => _showTextSearch = !_showTextSearch);
                            if (_showTextSearch) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) _searchFocusNode.requestFocus();
                              });
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.pureWhite,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymB,
                            ),
                          ),
                          icon: Icon(
                            _showTextSearch
                                ? Icons.keyboard_hide_rounded
                                : Icons.edit_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            'Ketik',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if (_lastResult != null) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 52,
                          child: IconButton(
                            tooltip: 'Lihat hasil terakhir',
                            onPressed: () =>
                                _showMedicineResultSheet(_lastResult!),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.pureWhite,
                              foregroundColor: AppColors.deepBlue,
                            ),
                            icon: const Icon(Icons.receipt_long_rounded),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoSectionCard extends StatelessWidget {
  const _InfoSectionCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.content,
    this.backgroundColor = AppColors.skyMist,
    this.borderColor,
    this.borderRadius = AppSpacing.asymA,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String content;
  final Color backgroundColor;
  final Color? borderColor;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: borderRadius,
        border: Border.all(
          color: borderColor ?? AppColors.cyanBlue.withValues(alpha: 0.16),
          width: 1.3,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: AppSpacing.asymB,
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 14.2,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondaryText,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
