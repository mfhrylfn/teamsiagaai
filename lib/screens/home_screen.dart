import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/first_aid_data.dart';
import '../services/gemini_api_service.dart';
import '../services/gemini_config_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/emergency_form_card.dart';
import '../widgets/gemini_settings_sheet.dart';
import '../widgets/home_cards.dart';
import '../widgets/organic_waves.dart';
import '../widgets/privacy_consent_sheet.dart';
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
  void initState() {
    super.initState();
    if (!GeminiConfigService.instance.hasAcceptedPrivacy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showPrivacyConsentDialog(context, requireAcceptance: true);
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _pushScreen(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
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
    await Clipboard.setData(ClipboardData(text: _buildEmergencyFormSummary()));
    try {
      await NotificationService().showNotification(
        id: 202,
        title: 'Ringkasan Darurat Disalin',
        body: 'Data $_selectedCondition siap dikirim ke 112 atau keluarga.',
      );
    } catch (_) {}
    if (!mounted) return;
    showAppSnackBar(
      context,
      'Ringkasan darurat berhasil disalin.',
      icon: Icons.check_circle_rounded,
    );
  }

  Future<void> _submitFormToGuide() async {
    if (_isSubmittingForm) return;
    if (!GeminiApiService.instance.isConfigured) {
      showGeminiErrorSnackBar(
        context,
        'Atur Gemini API Key dulu agar AI bisa memberi panduan sesuai kondisi.',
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
      _pushScreen(TriageResultScreen(scenario: scenario));
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingForm = false);
      showGeminiErrorSnackBar(context, e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmittingForm = false);
      showGeminiErrorSnackBar(context, 'Gagal terhubung ke AI: $e');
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
                        child: HeroCallCard(
                          onTap: () => _pushScreen(const LiveAiCallScreen()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TwoToneActionCard(
                            title: 'Foto Luka /\nGejala',
                            subtitle: 'Buka kamera\nlangsung',
                            icon: Icons.camera_alt_rounded,
                            badgeLabel: 'KAMERA',
                            isSolidBlue: true,
                            borderRadius: AppSpacing.asymA,
                            onTap: () => _pushScreen(
                              const ConditionAnalyzerScreen(initialTab: 0),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TwoToneActionCard(
                            title: 'Cek Obat\n(OCR)',
                            subtitle: 'Foto kemasan\nobat langsung',
                            icon: Icons.document_scanner_rounded,
                            badgeLabel: 'KAMERA',
                            isSolidBlue: false,
                            borderRadius: AppSpacing.asymB,
                            onTap: () => _pushScreen(
                              const MedicineOcrScreen(focusTextInput: false),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: CompactTextInputCard(
                            title: 'Ketik\nKeluhan',
                            icon: Icons.edit_note_rounded,
                            isSolidBlue: false,
                            borderRadius: AppSpacing.asymB,
                            onTap: () => _pushScreen(
                              const ConditionAnalyzerScreen(initialTab: 1),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: CompactTextInputCard(
                            title: 'Ketik\nNama Obat',
                            icon: Icons.medication_rounded,
                            isSolidBlue: true,
                            borderRadius: AppSpacing.asymA,
                            onTap: () => _pushScreen(
                              const MedicineOcrScreen(focusTextInput: true),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: OfflineGuideBannerCard(
                      onTap: () => _pushScreen(const OfflineGuideScreen()),
                    ),
                  ),
                  const SizedBox(height: 14),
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
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: EmergencyFormCard(
                      nameController: _nameController,
                      locationController: _locationController,
                      notesController: _notesController,
                      selectedCondition: _selectedCondition,
                      selectedConsciousness: _selectedConsciousness,
                      isSubmitting: _isSubmittingForm,
                      onConditionChanged: (val) =>
                          setState(() => _selectedCondition = val),
                      onConsciousnessChanged: (val) =>
                          setState(() => _selectedConsciousness = val),
                      onCopy: _copyFormSummary,
                      onSubmit: _submitFormToGuide,
                    ),
                  ),
                  const SizedBox(height: 22),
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
                                        child: QuickNumberTile(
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
