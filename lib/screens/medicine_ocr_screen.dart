import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../models/first_aid_data.dart';
import '../theme/app_theme.dart';
import '../widgets/live_camera_view.dart';
import '../widgets/organic_waves.dart';

/// Layar Cek Obat (OCR) dengan:
/// - Kamera langsung (nyalakan kamera + tombol pindai + flash)
/// - Input teks nama obat untuk analisis instan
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

  late MedicineInfo _activeMedicine;
  int _selectedPresetIndex = 0;
  bool _flashOn = false;
  bool _isScanning = false;
  late final AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _activeMedicine = FirstAidRepository.medicines.first;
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

  Future<void> _scanWithCamera() async {
    if (_isScanning) return;
    setState(() => _isScanning = true);
    final photo = await _cameraKey.currentState?.takePicture();
    if (!mounted) return;
    setState(() => _isScanning = false);

    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      setState(() {
        _activeMedicine = FirstAidRepository.searchMedicineByText(query);
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryBlue,
        content: Text(
          photo != null
              ? 'Kemasan difoto! Menampilkan informasi ${_activeMedicine.name}.'
              : 'Menampilkan hasil analisis ${_activeMedicine.name}.',
        ),
      ),
    );
  }

  void _searchMedicine(String rawQuery) {
    final q = rawQuery.trim();
    if (q.isEmpty) return;
    setState(() {
      _activeMedicine = FirstAidRepository.searchMedicineByText(q);
      _selectedPresetIndex = FirstAidRepository.medicines
          .indexWhere((m) => m.id == _activeMedicine.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final medicine = _activeMedicine;
    final screenHeight = MediaQuery.of(context).size.height;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final viewfinderHeight = screenHeight * 0.38;

    return Scaffold(
      backgroundColor: const Color(0xFF072B47),
      body: Stack(
        children: [
          // 1. Area Bidik Kamera Langsung (Atas)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: viewfinderHeight + 36,
            child: Stack(
              fit: StackFit.expand,
              children: [
                LiveCameraView(
                  key: _cameraKey,
                  lensDirection: CameraLensDirection.back,
                  flashOn: _flashOn,
                  fallbackLabel: 'Menyalakan kamera pemindai obat...',
                ),
                // Overlay gelap lembut agar brackets & teks terbaca jelas
                IgnorePointer(
                  child: Container(
                    color: const Color(0xFF042238).withValues(alpha: 0.28),
                  ),
                ),
                // Sudut pemindai hijau + garis laser animasi
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: topPadding * 0.35),
                    child: SizedBox(
                      width: 244,
                      height: 132,
                      child: CustomPaint(
                        painter: const ScanningBracketsPainter(
                          color: AppColors.safeGreenBright,
                          strokeWidth: 4.5,
                          cornerLength: 30,
                          cornerRadius: 16,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            children: [
                              AnimatedBuilder(
                                animation: _scanController,
                                builder: (context, _) {
                                  return Positioned(
                                    top: 10 + _scanController.value * 106,
                                    left: 10,
                                    right: 10,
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

                // Top Bar Kembali, Judul & Flash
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
                            color: Colors.black.withValues(alpha: 0.40),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.safeGreenBright
                                .withValues(alpha: 0.65),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.document_scanner_rounded,
                              color: Color(0xFF4ADE80),
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Cek Obat (OCR)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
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
                                : Colors.black.withValues(alpha: 0.40),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Icon(
                            _flashOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                            color: _flashOn
                                ? AppColors.primaryText
                                : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Panduan & tombol pindai cepat
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 46,
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.54),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Arahkan ke kemasan / strip obat',
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.8,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _isScanning ? null : _scanWithCamera,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: AppColors.pureWhite,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.camera_rounded, size: 16),
                        label: Text(
                          _isScanning ? '...' : 'Pindai',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. Panel Hasil (Sliding Sheet Putih Bawah) + Input Teks Obat
          Positioned(
            top: viewfinderHeight - 6,
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipPath(
              clipper: const SheetCurveClipper(curveHeight: 24),
              child: Container(
                color: AppColors.pureWhite,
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
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          12,
                          AppSpacing.screenPadding,
                          bottomPadding > 0 ? bottomPadding + 16 : 24,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // INPUT TEKS NAMA OBAT
                            Row(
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
                                      hintText:
                                          'Ketik nama obat (mis: Paracetamol)',
                                      hintStyle: const TextStyle(
                                        fontSize: 13.5,
                                        color: AppColors.tertiaryText,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.medication_rounded,
                                        color: AppColors.primaryBlue,
                                      ),
                                      suffixIcon: _searchController
                                              .text.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                              ),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() {});
                                              },
                                            )
                                          : null,
                                      filled: true,
                                      fillColor: AppColors.skyMist,
                                      border: OutlineInputBorder(
                                        borderRadius: AppSpacing.asymA,
                                        borderSide: BorderSide(
                                          color: AppColors.primaryBlue
                                              .withValues(alpha: 0.25),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: AppSpacing.asymA,
                                        borderSide: BorderSide(
                                          color: AppColors.primaryBlue
                                              .withValues(alpha: 0.25),
                                        ),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        _searchMedicine(_searchController.text),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryBlue,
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

                            const SizedBox(height: 10),

                            // Chip cepat obat umum
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: List.generate(
                                  FirstAidRepository.medicines.length,
                                  (index) {
                                    final item =
                                        FirstAidRepository.medicines[index];
                                    final active =
                                        index == _selectedPresetIndex &&
                                            item.id == _activeMedicine.id;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(
                                          item.name.split(' ').first,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: active
                                                ? AppColors.pureWhite
                                                : AppColors.primaryBlue,
                                          ),
                                        ),
                                        selected: active,
                                        selectedColor: AppColors.primaryBlue,
                                        backgroundColor: AppColors.skyMist,
                                        showCheckmark: false,
                                        side: BorderSide(
                                          color: AppColors.primaryBlue
                                              .withValues(alpha: 0.25),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 0,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        onSelected: (_) {
                                          setState(() {
                                            _selectedPresetIndex = index;
                                            _activeMedicine = item;
                                            _searchController.text = item.name;
                                          });
                                        },
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 240),
                              child: Column(
                                key: ValueKey(medicine.id),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          medicine.name,
                                          style: const TextStyle(
                                            fontSize: 23,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.primaryText,
                                            letterSpacing: -0.4,
                                            height: 1.15,
                                          ),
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
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: AppColors.primaryBlue
                                                .withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: Text(
                                          medicine.confidence,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryBlue,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // Badge Golongan Obat SOLID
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
                                          width: 11,
                                          height: 11,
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
                                    iconBg: AppColors.primaryBlue,
                                    title: 'Indikasi Utama',
                                    content: medicine.indication,
                                    backgroundColor: AppColors.featureBlueTint,
                                    borderColor: AppColors.primaryBlue
                                        .withValues(alpha: 0.24),
                                    borderRadius: AppSpacing.asymA,
                                  ),
                                  const SizedBox(height: 10),

                                  _InfoSectionCard(
                                    icon: Icons.schedule_rounded,
                                    iconColor: AppColors.pureWhite,
                                    iconBg: AppColors.safeGreen,
                                    title: 'Dosis Umum',
                                    content: medicine.dosage,
                                    backgroundColor: AppColors.safeTint,
                                    borderColor: AppColors.safeGreen
                                        .withValues(alpha: 0.26),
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
                                                padding:
                                                    const EdgeInsets.all(14),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Row(
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .warning_amber_rounded,
                                                          color: AppColors
                                                              .cautionAmber,
                                                          size: 19,
                                                        ),
                                                        SizedBox(width: 6),
                                                        Expanded(
                                                          child: Text(
                                                            'Peringatan & Efek Samping',
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: Color(
                                                                0xFF92400E,
                                                              ),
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
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            Color(0xFF78350F),
                                                        height: 1.4,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'Efek samping: ${medicine.sideEffects}',
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        color:
                                                            Color(0xFF92400E),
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
                                      border: Border.all(
                                        color: AppColors.softDivider,
                                      ),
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
                                            'Informasi kemasan. Verifikasi apoteker/dokter tetap diutamakan.',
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
                                ],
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
          color: borderColor ?? AppColors.primaryBlue.withValues(alpha: 0.16),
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
