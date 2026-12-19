import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/first_aid_data.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/organic_waves.dart';
import 'condition_analyzer_screen.dart';
import 'live_ai_call_screen.dart';
import 'medicine_ocr_screen.dart';
import 'offline_guide_screen.dart';
import 'triage_result_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // State Form Ringkasan Darurat
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String _selectedCondition = FirstAidRepository.conditionOptions.first;
  String _selectedConsciousness =
      FirstAidRepository.consciousnessOptions.first;

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _openLiveCall() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LiveAiCallScreen()),
    );
  }

  void _openConditionAnalyzer({required int initialTab}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConditionAnalyzerScreen(initialTab: initialTab),
      ),
    );
  }

  void _openMedicineOcr({required bool focusTextInput}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MedicineOcrScreen(focusTextInput: focusTextInput),
      ),
    );
  }

  void _openOfflineGuides() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const OfflineGuideScreen()),
    );
  }

  String _buildEmergencyFormSummary() {
    final name = _nameController.text.trim().isEmpty
        ? '(Belum diisi)'
        : _nameController.text.trim();
    final location = _locationController.text.trim().isEmpty
        ? '(Belum diisi)'
        : _locationController.text.trim();
    final notes = _notesController.text.trim().isEmpty
        ? '-'
        : _notesController.text.trim();

    return [
      'RINGKASAN DARURAT — aku bantu',
      'Nama Korban/Pelapor : $name',
      'Lokasi Kejadian     : $location',
      'Kondisi Utama       : $_selectedCondition',
      'Status Kesadaran    : $_selectedConsciousness',
      'Catatan Tambahan    : $notes',
      '',
      'Nomor Darurat: 112 | Ambulans: 119 | Damkar: 113',
      'Catatan: Bukan pengganti tenaga medis profesional.',
    ].join('\n');
  }

  Future<void> _copyFormSummary() async {
    await Clipboard.setData(
      ClipboardData(text: _buildEmergencyFormSummary()),
    );
    try {
      await NotificationService().showNotification(
        id: 202,
        title: 'Ringkasan Darurat Disalin',
        body: 'Data $_selectedCondition siap dikirim ke 112 atau keluarga.',
      );
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.primaryBlue,
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text('Form ringkasan darurat berhasil disalin.'),
            ),
          ],
        ),
      ),
    );
  }

  void _submitFormToGuide() {
    final combined = [
      _selectedCondition,
      _selectedConsciousness,
      _notesController.text.trim(),
    ].where((s) => s.isNotEmpty).join(', ');
    final scenario = FirstAidRepository.analyzeConditionText(combined);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TriageResultScreen(scenario: scenario),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header Wave SOLID BIRU + Hero Card (2 warna: Putih & Biru)
                  Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 48),
                        child: ClipPath(
                          clipper: const HeaderWaveClipper(waveDepth: 36),
                          child: Container(
                            width: double.infinity,
                            color: AppColors.primaryBlue,
                            child: CustomPaint(
                              painter: const OrganicHeaderDecorationPainter(
                                accentColor: Colors.white,
                              ),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  AppSpacing.screenPadding,
                                  topPadding + 16,
                                  AppSpacing.screenPadding,
                                  98,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Expanded(
                                          child: Row(
                                            children: [
                                              AkuBantuLogoMark(size: 44),
                                              SizedBox(width: 12),
                                              Flexible(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'aku bantu',
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 22,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color:
                                                            AppColors.pureWhite,
                                                        letterSpacing: -0.4,
                                                        height: 1.05,
                                                      ),
                                                    ),
                                                    Text(
                                                      'Pertolongan Pertama AI',
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            Color(0xFFE0F2FE),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.pureWhite,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.14),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              PulsingDot(
                                                color: AppColors.primaryBlue,
                                                size: 7,
                                              ),
                                              SizedBox(width: 6),
                                              Text(
                                                '24/7 SIAGA',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.primaryBlue,
                                                  letterSpacing: 0.3,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    const Text(
                                      'Ada keadaan darurat?\nKami siap bantu.',
                                      style: TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.pureWhite,
                                        height: 1.18,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Panduan tenang, cepat, dan terstruktur dalam hitungan detik.',
                                      style: TextStyle(
                                        fontSize: 13.8,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            Colors.white.withValues(alpha: 0.92),
                                        height: 1.38,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      Positioned(
                        left: AppSpacing.screenPadding,
                        right: AppSpacing.screenPadding,
                        bottom: 0,
                        child: _HeroCallCard(onTap: _openLiveCall),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 2. Aksi Kamera Langsung (Putih & Biru Asimetris)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _TwoToneActionCard(
                            title: 'Foto Luka /\nGejala',
                            subtitle: 'Buka kamera\nlangsung',
                            icon: Icons.camera_alt_rounded,
                            badgeLabel: 'KAMERA',
                            isSolidBlue: true,
                            borderRadius: AppSpacing.asymA,
                            onTap: () => _openConditionAnalyzer(initialTab: 0),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _TwoToneActionCard(
                            title: 'Cek Obat\n(OCR)',
                            subtitle: 'Pindai kemasan\nobat langsung',
                            icon: Icons.document_scanner_rounded,
                            badgeLabel: 'KAMERA',
                            isSolidBlue: false,
                            borderRadius: AppSpacing.asymB,
                            onTap: () => _openMedicineOcr(focusTextInput: false),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 3. Aksi Input Teks (Analisis Luka/Kondisi & Obat via Teks)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _CompactTextInputCard(
                            title: 'Input Teks\nKondisi',
                            icon: Icons.edit_note_rounded,
                            isSolidBlue: false,
                            borderRadius: AppSpacing.asymB,
                            onTap: () => _openConditionAnalyzer(initialTab: 1),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _CompactTextInputCard(
                            title: 'Input Teks\nNama Obat',
                            icon: Icons.medication_rounded,
                            isSolidBlue: true,
                            borderRadius: AppSpacing.asymA,
                            onTap: () => _openMedicineOcr(focusTextInput: true),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. Panduan Pertolongan Offline (Solid Biru Asimetris)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: _OfflineGuideBannerCard(onTap: _openOfflineGuides),
                  ),

                  const SizedBox(height: 14),

                  // Bilah Info Ringkas
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primaryBlue.withValues(alpha: 0.30),
                          width: 1.3,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color: AppColors.primaryBlue,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Tanpa Login • Bantuan Instan Pertolongan Pertama',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryBlueDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 5. RINGKASAN DARURAT (BERUPA FORM INTERAKTIF)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: _buildEmergencySummaryFormCard(),
                  ),

                  const SizedBox(height: 22),

                  // 6. Panel Bawah SOLID Biru dengan Grid Nomor Darurat Cepat
                  ClipPath(
                    clipper: const AsymmetricDomeTopClipper(heightOffset: 24),
                    child: Container(
                      width: double.infinity,
                      color: AppColors.primaryBlue,
                      child: CustomPaint(
                        painter: const SolidCardDecorationPainter(
                          color: Colors.white,
                          alignLeft: true,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenPadding,
                            30,
                            AppSpacing.screenPadding,
                            24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Nomor Darurat Cepat',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.pureWhite,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Bebas Pulsa',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFE0F2FE),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: List.generate(
                                  FirstAidRepository.emergencyContacts.length,
                                  (index) {
                                    final item = FirstAidRepository
                                        .emergencyContacts[index];
                                    return Expanded(
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          right: index == 2 ? 0 : 10,
                                        ),
                                        child: _QuickNumberTile(
                                          contact: item,
                                          isAlt: index.isOdd,
                                          onTap: () => showEmergencyCallSheet(
                                            context,
                                            number: item.number,
                                            serviceLabel: item.label,
                                            accentColor: item.number == '112'
                                                ? AppColors.emergencyRed
                                                : AppColors.primaryBlue,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Panggilan Darurat 112 (Pengecualian warna MERAH)
          const _EmergencyBottomBar(),
        ],
      ),
    );
  }

  Widget _buildEmergencySummaryFormCard() {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius: AppSpacing.asymPanel,
              boxShadow: AppShadows.softCard,
              border: Border.all(
                color: AppColors.primaryBlue,
                width: 1.8,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(right: 46),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ringkasan Darurat',
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryBlueDark,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Isi data cepat untuk disalin atau diteruskan ke panduan',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Nama Korban / Pelapor
                const _FormLabel('Nama Korban / Pelapor'),
                const SizedBox(height: 6),
                _buildBlueTextField(
                  controller: _nameController,
                  hint: 'Mis: Budi Santoso',
                  icon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: 12),

                // Lokasi Kejadian
                const _FormLabel('Lokasi / Alamat Kejadian'),
                const SizedBox(height: 6),
                _buildBlueTextField(
                  controller: _locationController,
                  hint: 'Mis: Jl. Merdeka No. 12, Jakarta',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 12),

                // Kondisi Utama (Dropdown)
                const _FormLabel('Kondisi Utama / Gejala'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCondition,
                  isExpanded: true,
                  dropdownColor: AppColors.pureWhite,
                  iconEnabledColor: AppColors.primaryBlue,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlueDark,
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.medical_services_outlined,
                      color: AppColors.primaryBlue,
                    ),
                    filled: true,
                    fillColor: AppColors.skyMist,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: const BorderSide(
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: BorderSide(
                        color: AppColors.primaryBlue.withValues(alpha: 0.35),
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
                  items: FirstAidRepository.conditionOptions
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(
                            item,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedCondition = value);
                  },
                ),
                const SizedBox(height: 12),

                // Status Kesadaran (Pilihan Putih / Biru)
                const _FormLabel('Status Kesadaran Korban'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: FirstAidRepository.consciousnessOptions.map((opt) {
                    final active = _selectedConsciousness == opt;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedConsciousness = opt),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primaryBlue
                              : AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.primaryBlue,
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          opt,
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                            color: active
                                ? AppColors.pureWhite
                                : AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Catatan Tambahan
                const _FormLabel('Catatan Tambahan / Alergi'),
                const SizedBox(height: 6),
                _buildBlueTextField(
                  controller: _notesController,
                  hint: 'Kronologi singkat, riwayat penyakit, atau alergi obat...',
                  icon: Icons.notes_rounded,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),

                // 2 Tombol Aksi Form (Putih outline biru & Biru solid)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: _copyFormSummary,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryBlue,
                            side: const BorderSide(
                              color: AppColors.primaryBlue,
                              width: 1.7,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymB,
                            ),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text(
                            'Salin',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _submitFormToGuide,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: AppColors.pureWhite,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymA,
                            ),
                          ),
                          icon: const Icon(Icons.assignment_turned_in_rounded,
                              size: 19),
                          label: const Text(
                            'Lihat Panduan',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Floating corner icon button (Biru solid)
        Positioned(
          top: 0,
          right: 14,
          child: Material(
            color: AppColors.primaryBlue,
            shape: const CircleBorder(),
            elevation: 5,
            shadowColor: AppColors.primaryBlue.withValues(alpha: 0.40),
            child: InkWell(
              onTap: _copyFormSummary,
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.share_rounded,
                  color: AppColors.pureWhite,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBlueTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: AppColors.primaryBlueDark,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          color: AppColors.primaryBlue.withValues(alpha: 0.52),
        ),
        prefixIcon: Icon(icon, color: AppColors.primaryBlue),
        filled: true,
        fillColor: AppColors.skyMist,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: AppSpacing.asymA,
          borderSide: BorderSide(
            color: AppColors.primaryBlue.withValues(alpha: 0.35),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppSpacing.asymA,
          borderSide: BorderSide(
            color: AppColors.primaryBlue.withValues(alpha: 0.35),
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
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        color: AppColors.primaryBlueDark,
      ),
    );
  }
}

class _HeroCallCard extends StatelessWidget {
  const _HeroCallCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: AppSpacing.asymPanel,
        boxShadow: AppShadows.elevatedHero,
        border: Border.all(
          color: AppColors.primaryBlue.withValues(alpha: 0.20),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.asymA,
          child: Ink(
            decoration: const BoxDecoration(
              color: AppColors.primaryBlueDark,
              borderRadius: AppSpacing.asymA,
            ),
            child: ClipRRect(
              borderRadius: AppSpacing.asymA,
              child: CustomPaint(
                painter: const SolidCardDecorationPainter(
                  color: Colors.white,
                  alignLeft: false,
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: const BoxDecoration(
                          color: AppColors.pureWhite,
                          borderRadius: AppSpacing.asymB,
                        ),
                        child: const Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              left: 10,
                              top: 13,
                              child: Icon(
                                Icons.videocam_rounded,
                                color: AppColors.primaryBlue,
                                size: 25,
                              ),
                            ),
                            Positioned(
                              right: 8,
                              bottom: 10,
                              child: Icon(
                                Icons.mic_rounded,
                                color: AppColors.primaryBlueDark,
                                size: 21,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Mulai Panggilan Darurat AI',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.pureWhite,
                                height: 1.2,
                                letterSpacing: -0.2,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Bicara & nyalakan kamera langsung',
                              style: TextStyle(
                                fontSize: 12.8,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFE0F2FE),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: AppColors.pureWhite,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.primaryBlueDark,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TwoToneActionCard extends StatelessWidget {
  const _TwoToneActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeLabel,
    required this.isSolidBlue,
    required this.borderRadius,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String badgeLabel;
  final bool isSolidBlue;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isSolidBlue ? AppColors.primaryBlue : AppColors.pureWhite;
    final fg = isSolidBlue ? AppColors.pureWhite : AppColors.primaryBlueDark;
    final subFg = isSolidBlue
        ? Colors.white.withValues(alpha: 0.90)
        : AppColors.primaryBlue;
    final iconBg = isSolidBlue ? AppColors.pureWhite : AppColors.primaryBlue;
    final iconFg = isSolidBlue ? AppColors.primaryBlue : AppColors.pureWhite;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius,
        border: Border.all(
          color: AppColors.primaryBlue,
          width: 1.8,
        ),
        boxShadow: AppShadows.softCard,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: CustomPaint(
          painter: SolidCardDecorationPainter(
            color: isSolidBlue ? Colors.white : AppColors.primaryBlue,
            alignLeft: !isSolidBlue,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: iconBg,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(18),
                              topRight: Radius.circular(8),
                              bottomLeft: Radius.circular(8),
                              bottomRight: Radius.circular(18),
                            ),
                          ),
                          child: Icon(icon, color: iconFg, size: 25),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSolidBlue
                                  ? Colors.white.withValues(alpha: 0.24)
                                  : AppColors.featureBlueTint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              badgeLabel,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isSolidBlue
                                    ? AppColors.pureWhite
                                    : AppColors.primaryBlue,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: fg,
                        height: 1.18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w600,
                        color: subFg,
                        height: 1.32,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactTextInputCard extends StatelessWidget {
  const _CompactTextInputCard({
    required this.title,
    required this.icon,
    required this.isSolidBlue,
    required this.borderRadius,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSolidBlue;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isSolidBlue ? AppColors.primaryBlueDark : AppColors.pureWhite;
    final fg = isSolidBlue ? AppColors.pureWhite : AppColors.primaryBlueDark;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius,
        border: Border.all(
          color: isSolidBlue ? AppColors.primaryBlueDark : AppColors.primaryBlue,
          width: 1.6,
        ),
        boxShadow: AppShadows.softCard,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isSolidBlue
                        ? AppColors.pureWhite
                        : AppColors.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: isSolidBlue
                        ? AppColors.primaryBlueDark
                        : AppColors.pureWhite,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: fg,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineGuideBannerCard extends StatelessWidget {
  const _OfflineGuideBannerCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: AppSpacing.asymA,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppSpacing.asymA,
        child: CustomPaint(
          painter: const SolidCardDecorationPainter(alignLeft: false),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: AppSpacing.asymB,
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.primaryBlue,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'TANPA INTERNET • 6 PROTOKOL',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.pureWhite,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Panduan Pertolongan Offline',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.pureWhite,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Luka bakar, tersedak, pingsan & CPR siap pakai.',
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Buka',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickNumberTile extends StatelessWidget {
  const _QuickNumberTile({
    required this.contact,
    required this.isAlt,
    required this.onTap,
  });

  final EmergencyContactItem contact;
  final bool isAlt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent =
        contact.number == '112' ? AppColors.emergencyRed : AppColors.primaryBlue;

    return Material(
      color: AppColors.pureWhite,
      borderRadius: isAlt ? AppSpacing.asymB : AppSpacing.asymA,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      child: InkWell(
        onTap: onTap,
        borderRadius: isAlt ? AppSpacing.asymB : AppSpacing.asymA,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          child: Column(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  contact.icon,
                  color: AppColors.pureWhite,
                  size: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                contact.number,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: accent,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                contact.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmergencyBottomBar extends StatelessWidget {
  const _EmergencyBottomBar();

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      width: double.infinity,
      color: AppColors.emergencyRed,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        12,
        AppSpacing.screenPadding,
        bottomPadding > 0 ? bottomPadding + 8 : 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: AppSpacing.minTouchTarget,
            child: ElevatedButton.icon(
              onPressed: () => showEmergencyCallSheet(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.pureWhite,
                foregroundColor: AppColors.emergencyRed,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.asymA,
                ),
              ),
              icon: const Icon(Icons.phone_in_talk_rounded, size: 22),
              label: const Text(
                'PANGGIL DARURAT 112',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bukan pengganti tenaga medis profesional.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.90),
            ),
          ),
        ],
      ),
    );
  }
}
