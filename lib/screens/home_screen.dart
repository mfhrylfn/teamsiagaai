import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/first_aid_data.dart';
import '../services/gemini_api_service.dart';
import '../services/gemini_config_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/gemini_settings_sheet.dart';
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
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String _selectedCondition = FirstAidRepository.conditionOptions.first;
  String _selectedConsciousness =
      FirstAidRepository.consciousnessOptions.first;
  bool _isSubmittingForm = false;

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
      'RINGKASAN DARURAT — Aku Bantu',
      'Nama Korban/Pelapor : $name',
      'Lokasi Kejadian     : $location',
      'Kondisi Utama       : $_selectedCondition',
      'Status Kesadaran    : $_selectedConsciousness',
      'Catatan Tambahan    : $notes',
      '',
      'Nomor Darurat: 112 | Ambulans: 119 | Damkar: 113',
      'Aku bantu, tapi aku bukan pengganti tenaga medis profesional.',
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
              child: Text('Ringkasan darurat berhasil disalin.'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitFormToGuide() async {
    if (_isSubmittingForm) return;
    if (!GeminiApiService.instance.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.deepBlue,
          content: const Text(
            'Atur Gemini API Key dulu agar AI bisa memberi panduan sesuai kondisi.',
          ),
          action: SnackBarAction(
            label: 'Atur',
            textColor: AppColors.iceBlue,
            onPressed: () => showGeminiSettingsSheet(context),
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmittingForm = true);
    try {
      final name = _nameController.text.trim();
      final location = _locationController.text.trim();
      final notes = _notesController.text.trim();
      final detailedPrompt = [
        'Kondisi Utama: $_selectedCondition',
        'Status Kesadaran: $_selectedConsciousness',
        if (name.isNotEmpty) 'Nama Korban/Pelapor: $name',
        if (location.isNotEmpty) 'Lokasi: $location',
        if (notes.isNotEmpty) 'Catatan Tambahan: $notes',
      ].join('\n');
      final scenario = await GeminiApiService.instance.analyzeCondition(
        text: detailedPrompt,
      );
      if (!mounted) return;
      setState(() => _isSubmittingForm = false);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TriageResultScreen(scenario: scenario),
        ),
      );
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingForm = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.emergencyRed,
          content: Text(e.message),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingForm = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.emergencyRed,
          content: Text('Gagal terhubung ke AI: $e'),
        ),
      );
    }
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
                  // 1. Header Wave Biru + Hero Card Mode Panggilan AI
                  Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 54),
                        child: ClipPath(
                          clipper: const HeaderWaveClipper(waveDepth: 36),
                          child: Container(
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: AppColors.headerGradient,
                            ),
                            child: CustomPaint(
                              painter: const OrganicHeaderDecorationPainter(
                                accentColor: Colors.white,
                              ),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  AppSpacing.screenPadding,
                                  topPadding + 16,
                                  AppSpacing.screenPadding,
                                  102,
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
                                              AkuBantuLogoMark(size: 46),
                                              SizedBox(width: 12),
                                              Flexible(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Aku Bantu',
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
                                                            AppColors.iceBlue,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ValueListenableBuilder<bool>(
                                          valueListenable: GeminiConfigService
                                              .instance.configuredNotifier,
                                          builder: (context, hasKey, _) {
                                            return InkWell(
                                              onTap: () =>
                                                  showGeminiSettingsSheet(
                                                context,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 7,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.pureWhite,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withValues(
                                                        alpha: 0.14,
                                                      ),
                                                      blurRadius: 10,
                                                      offset:
                                                          const Offset(0, 4),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    PulsingDot(
                                                      color: hasKey
                                                          ? AppColors.safeGreen
                                                          : AppColors
                                                              .cautionAmber,
                                                      size: 7,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    const Text(
                                                      '24/7 SIAGA',
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        color:
                                                            AppColors.deepBlue,
                                                        letterSpacing: 0.3,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Icon(
                                                      hasKey
                                                          ? Icons
                                                              .auto_awesome_rounded
                                                          : Icons
                                                              .vpn_key_rounded,
                                                      size: 13,
                                                      color: hasKey
                                                          ? AppColors.safeGreen
                                                          : AppColors
                                                              .cautionAmber,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    const Text(
                                      'Ada keadaan darurat\naku siap bantu',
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
                                      'Panduan tenang, lugas, dan gampang diikuti dalam hitungan detik.',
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

                  // 2. Aksi Kamera Langsung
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
                            subtitle: 'Foto kemasan\nobat langsung',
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

                  // 3. Aksi Input Teks
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _CompactTextInputCard(
                            title: 'Ketik\nKeluhan',
                            icon: Icons.edit_note_rounded,
                            isSolidBlue: false,
                            borderRadius: AppSpacing.asymB,
                            onTap: () => _openConditionAnalyzer(initialTab: 1),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _CompactTextInputCard(
                            title: 'Ketik\nNama Obat',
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

                  // 4. Buku Panduan Darurat Cepat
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
                        color: AppColors.iceBlue.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.softBlue.withValues(alpha: 0.65),
                          width: 1.3,
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            color: AppColors.deepBlue,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Tanpa Login • Bantuan Cepat Pertolongan Pertama AI',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w800,
                                color: AppColors.deepBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 5. FORM RINGKASAN DARURAT
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: _buildEmergencySummaryFormCard(),
                  ),

                  const SizedBox(height: 22),

                  // 6. Panel Bawah Nomor Darurat Cepat
                  ClipPath(
                    clipper: const AsymmetricDomeTopClipper(heightOffset: 24),
                    child: Container(
                      width: double.infinity,
                      color: AppColors.deepBlue,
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
                                      color: AppColors.iceBlue,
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
                                                : AppColors.cyanBlue,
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
                color: AppColors.cyanBlue,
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
                        'Catatan Kondisi Cepat',
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.deepBlue,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Isi info singkat untuk dikirim ke 112 atau langsung tanya AI',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.cyanBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                const _FormLabel('Nama Korban / Pelapor'),
                const SizedBox(height: 6),
                _buildBlueTextField(
                  controller: _nameController,
                  hint: 'Mis: Budi Santoso',
                  icon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: 12),

                const _FormLabel('Lokasi / Alamat Kejadian'),
                const SizedBox(height: 6),
                _buildBlueTextField(
                  controller: _locationController,
                  hint: 'Mis: Jl. Merdeka No. 12, Jakarta',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 12),

                const _FormLabel('Kondisi Utama / Gejala'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCondition,
                  isExpanded: true,
                  dropdownColor: AppColors.pureWhite,
                  iconEnabledColor: AppColors.cyanBlue,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepBlue,
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.medical_services_outlined,
                      color: AppColors.cyanBlue,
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
                        color: AppColors.cyanBlue,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppSpacing.asymA,
                      borderSide: BorderSide(
                        color: AppColors.cyanBlue.withValues(alpha: 0.35),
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

                const _FormLabel('Kesadaran Korban'),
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
                              ? AppColors.cyanBlue
                              : AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.cyanBlue,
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
                                : AppColors.cyanBlue,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                const _FormLabel('Cerita Singkat / Alergi Obat'),
                const SizedBox(height: 6),
                _buildBlueTextField(
                  controller: _notesController,
                  hint: 'Ceritakan kejadian singkat atau alergi obat kalau ada...',
                  icon: Icons.notes_rounded,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          onPressed: _copyFormSummary,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.deepBlue,
                            side: const BorderSide(
                              color: AppColors.cyanBlue,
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
                          onPressed:
                              _isSubmittingForm ? null : _submitFormToGuide,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.deepBlue,
                            foregroundColor: AppColors.pureWhite,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppSpacing.asymA,
                            ),
                          ),
                          icon: _isSubmittingForm
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: AppColors.pureWhite,
                                    strokeWidth: 2.3,
                                  ),
                                )
                              : const Icon(
                                  Icons.assignment_turned_in_rounded,
                                  size: 19,
                                ),
                          label: Text(
                            _isSubmittingForm
                                ? 'Menganalisis AI...'
                                : 'Lihat Panduan AI',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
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

        Positioned(
          top: 0,
          right: 14,
          child: Material(
            color: AppColors.cyanBlue,
            shape: const CircleBorder(),
            elevation: 5,
            shadowColor: AppColors.cyanBlue.withValues(alpha: 0.40),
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
        color: AppColors.deepBlue,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          color: AppColors.cyanBlue.withValues(alpha: 0.58),
        ),
        prefixIcon: Icon(icon, color: AppColors.cyanBlue),
        filled: true,
        fillColor: AppColors.skyMist,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: AppSpacing.asymA,
          borderSide: BorderSide(
            color: AppColors.cyanBlue.withValues(alpha: 0.35),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppSpacing.asymA,
          borderSide: BorderSide(
            color: AppColors.cyanBlue.withValues(alpha: 0.35),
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
        color: AppColors.deepBlue,
      ),
    );
  }
}

/// Hero Card Mode Panggilan AI dengan animasi subtle glow, pulse, dan animated gradient border
/// selaras dengan palet warna biru: #086A9F, #1599CE, #78C7E8, #D9EEF6.
class _HeroCallCard extends StatefulWidget {
  const _HeroCallCard({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_HeroCallCard> createState() => _HeroCallCardState();
}

class _HeroCallCardState extends State<_HeroCallCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_glowController.value);
        final borderColor = Color.lerp(
          AppColors.softBlue,
          AppColors.cyanBlue,
          t,
        )!;
        final glowBlur = 18.0 + (t * 14.0);
        final glowSpread = 0.5 + (t * 2.5);
        final ringAlpha = 0.24 + (t * 0.30);

        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.asymPanel,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(AppColors.iceBlue, AppColors.softBlue, t)!,
                borderColor,
                Color.lerp(AppColors.cyanBlue, AppColors.deepBlue, t)!,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.cyanBlue.withValues(alpha: ringAlpha),
                blurRadius: glowBlur,
                spreadRadius: glowSpread,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: AppColors.softBlue.withValues(alpha: 0.22 + (t * 0.18)),
                blurRadius: 24 + (t * 10),
                spreadRadius: 1,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: child,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(31),
            topRight: const Radius.circular(12),
            bottomLeft: const Radius.circular(19),
            bottomRight: const Radius.circular(31),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: AppSpacing.asymA,
            child: Ink(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.deepBlue,
                    AppColors.cyanBlue,
                  ],
                ),
                borderRadius: AppSpacing.asymA,
              ),
              child: ClipRRect(
                borderRadius: AppSpacing.asymA,
                child: CustomPaint(
                  painter: const SolidCardDecorationPainter(
                    color: AppColors.iceBlue,
                    alignLeft: false,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: AppColors.pureWhite,
                            borderRadius: AppSpacing.asymB,
                            border: Border.all(
                              color: AppColors.iceBlue,
                              width: 2,
                            ),
                          ),
                          child: const Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: 10,
                                top: 13,
                                child: Icon(
                                  Icons.videocam_rounded,
                                  color: AppColors.cyanBlue,
                                  size: 25,
                                ),
                              ),
                              Positioned(
                                right: 8,
                                bottom: 10,
                                child: Icon(
                                  Icons.mic_rounded,
                                  color: AppColors.deepBlue,
                                  size: 21,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.iceBlue.withValues(alpha: 0.24),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.softBlue
                                        .withValues(alpha: 0.65),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PulsingDot(
                                      color: AppColors.iceBlue,
                                      size: 5,
                                    ),
                                    SizedBox(width: 5),
                                    Text(
                                      'MODE PANGGILAN AI',
                                      style: TextStyle(
                                        fontSize: 9.8,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.iceBlue,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'Mulai Panggilan Darurat AI',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.pureWhite,
                                  height: 1.18,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Ngobrol & arahkan kamera langsung ke AI',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.iceBlue,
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
                            color: AppColors.deepBlue,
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
    final bg = isSolidBlue ? AppColors.cyanBlue : AppColors.pureWhite;
    final fg = isSolidBlue ? AppColors.pureWhite : AppColors.deepBlue;
    final subFg = isSolidBlue
        ? Colors.white.withValues(alpha: 0.92)
        : AppColors.cyanBlue;
    final iconBg = isSolidBlue ? AppColors.pureWhite : AppColors.cyanBlue;
    final iconFg = isSolidBlue ? AppColors.cyanBlue : AppColors.pureWhite;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius,
        border: Border.all(
          color: AppColors.cyanBlue,
          width: 1.8,
        ),
        boxShadow: AppShadows.softCard,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: CustomPaint(
          painter: SolidCardDecorationPainter(
            color: isSolidBlue ? Colors.white : AppColors.softBlue,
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
                                  : AppColors.iceBlue,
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
                                    : AppColors.deepBlue,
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
    final bg = isSolidBlue ? AppColors.deepBlue : AppColors.pureWhite;
    final fg = isSolidBlue ? AppColors.pureWhite : AppColors.deepBlue;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: borderRadius,
        border: Border.all(
          color: isSolidBlue ? AppColors.deepBlue : AppColors.cyanBlue,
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
                        : AppColors.cyanBlue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: isSolidBlue
                        ? AppColors.deepBlue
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
        color: AppColors.cyanBlue,
        borderRadius: AppSpacing.asymA,
        boxShadow: [
          BoxShadow(
            color: AppColors.cyanBlue.withValues(alpha: 0.28),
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
                        color: AppColors.cyanBlue,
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
                              'SIAP PAKAI • 6 PANDUAN DARURAT',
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
                            'Panduan Pertolongan Cepat',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.pureWhite,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Luka bakar, tersedak, pingsan & tekan dada siap dibuka kapan saja.',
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
                          color: AppColors.deepBlue,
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
        contact.number == '112' ? AppColors.emergencyRed : AppColors.deepBlue;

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
            'Aku bantu, tapi aku bukan pengganti tenaga medis profesional.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.94),
            ),
          ),
        ],
      ),
    );
  }
}
