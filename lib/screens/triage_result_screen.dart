import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/first_aid_data.dart';
import '../services/notification_service.dart';
import '../services/platform_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/captured_image_preview.dart';
import '../widgets/organic_waves.dart';

class TriageResultScreen extends StatefulWidget {
  const TriageResultScreen({
    super.key,
    required this.scenario,
  });

  final FirstAidScenario scenario;

  @override
  State<TriageResultScreen> createState() => _TriageResultScreenState();
}

class _TriageResultScreenState extends State<TriageResultScreen> {
  final Set<int> _completedSteps = {};

  @override
  void dispose() {
    unawaited(deleteLocalFileIfExists(widget.scenario.capturedImagePath));
    super.dispose();
  }

  Future<void> _copySummary() async {
    await Clipboard.setData(
      ClipboardData(text: widget.scenario.toClipboardSummary()),
    );
    try {
      await NotificationService().showNotification(
        id: 201,
        title: 'Ringkasan Disalin',
        body: 'Ringkasan penanganan ${widget.scenario.title} siap dibagikan.',
      );
    } catch (_) {}
    if (!mounted) return;
    showAppSnackBar(
      context,
      'Ringkasan berhasil disalin ke papan klip.',
      backgroundColor: AppColors.primaryText,
      icon: Icons.check_circle_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scenario = widget.scenario;
    final triage = scenario.triage;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.skyMist,
      body: Column(
        children: [
          // Konten Scrollable
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Wave Biru dengan Banner Triage Overlapping
                  Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: ClipPath(
                          clipper: const HeaderWaveClipper(waveDepth: 30),
                          child: Container(
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: AppColors.headerGradient,
                            ),
                            child: CustomPaint(
                              painter: OrganicHeaderDecorationPainter(),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  topPadding + 10,
                                  20,
                                  68,
                                ),
                                child: Row(
                                  children: [
                                    InkWell(
                                      onTap: () => Navigator.of(context).pop(),
                                      borderRadius: BorderRadius.circular(999),
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.20),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.32),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.arrow_back_ios_new_rounded,
                                          color: AppColors.pureWhite,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Panduan Pertolongan Pertama',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.pureWhite,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${scenario.isAiGenerated ? "Hasil Analisis Aku Bantu AI" : "Panduan Darurat"} • ${scenario.category}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.white
                                                  .withValues(alpha: 0.88),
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
                      ),

                      // Banner Triage Otomatis menumpuk di atas lekukan header
                      Positioned(
                        left: AppSpacing.screenPadding,
                        right: AppSpacing.screenPadding,
                        bottom: 0,
                        child: _TriageBanner(triage: triage),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Ringkasan Kondisi
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: SoftCard(
                      customBorderRadius: AppSpacing.asymA,
                      padding: const EdgeInsets.all(18),
                      border: Border.all(
                        color: triage.accentColor.withValues(alpha: 0.25),
                        width: 1.4,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: triage.accentColor,
                              borderRadius: AppSpacing.asymB,
                            ),
                            child: Icon(
                              scenario.icon,
                              color: AppColors.pureWhite,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Ringkasan Kondisi',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryBlue,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  scenario.title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryText,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  scenario.summary,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: AppColors.secondaryText,
                                    height: 1.48,
                                  ),
                                ),
                                if (scenario.capturedImagePath != null) ...[
                                  const SizedBox(height: 12),
                                  CapturedImagePreview(
                                    imagePath: scenario.capturedImagePath!,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Judul Langkah Penanganan + Progress
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Langkah Penanganan',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.featureBlueTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_completedSteps.length}/${scenario.steps.length} Selesai',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Timeline Langkah Penanganan (gaya garis vertikal + kartu putih ala referensi gambar 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Column(
                      children: List.generate(scenario.steps.length, (index) {
                        final step = scenario.steps[index];
                        final isDone = _completedSteps.contains(index);
                        final isLast = index == scenario.steps.length - 1;
                        return _StepTimelineCard(
                          step: step,
                          isDone: isDone,
                          isLast: isLast,
                          onTap: () {
                            setState(() {
                              if (isDone) {
                                _completedSteps.remove(index);
                              } else {
                                _completedSteps.add(index);
                              }
                            });
                          },
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Kotak Peringatan Merah ("JANGAN LAKUKAN!") solid header + kontras tinggi
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.emergencyTint,
                        borderRadius: AppSpacing.asymA,
                        border: Border.all(
                          color: AppColors.emergencyRed,
                          width: 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                AppColors.emergencyRed.withValues(alpha: 0.14),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: AppSpacing.asymA,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              color: AppColors.emergencyRed,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 11,
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.block_rounded,
                                    color: AppColors.pureWhite,
                                    size: 20,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'JANGAN LAKUKAN!',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.pureWhite,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: scenario.doNotList
                                    .map(
                                      (item) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 7),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              '•  ',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.emergencyRed,
                                              ),
                                            ),
                                            Expanded(
                                              child: Text(
                                                item,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF7F1D1D),
                                                  height: 1.4,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    child: Text(
                      'Aku bantu, tapi aku bukan pengganti tenaga medis profesional.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Sticky Split Bottom Bar
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              14,
              AppSpacing.screenPadding,
              bottomPadding > 0 ? bottomPadding + 8 : 16,
            ),
            decoration: BoxDecoration(
              color: AppColors.pureWhite,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: AppSpacing.minTouchTarget,
                    child: OutlinedButton.icon(
                      onPressed: _copySummary,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryBlue,
                        side: const BorderSide(
                          color: AppColors.primaryBlue,
                          width: 1.8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusButton),
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 19),
                      label: const Text(
                        'Salin Ringkasan',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: AppSpacing.minTouchTarget,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.emergencyGradient,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusButton),
                        boxShadow: AppShadows.emergencyButton,
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => showEmergencyCallSheet(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: AppColors.pureWhite,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusButton,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.phone_in_talk_rounded, size: 20),
                        label: const Text(
                          'Panggil 112',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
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

class _TriageBanner extends StatelessWidget {
  const _TriageBanner({required this.triage});

  final TriageLevel triage;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: triage.accentColor,
        borderRadius: AppSpacing.asymA,
        boxShadow: [
          BoxShadow(
            color: triage.accentColor.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.pureWhite,
                shape: BoxShape.circle,
              ),
              child: Icon(
                triage.icon,
                color: triage.accentColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'TINGKAT URGENSI',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: 0.88),
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    triage.badgeTitle,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.pureWhite,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepTimelineCard extends StatelessWidget {
  const _StepTimelineCard({
    required this.step,
    required this.isDone,
    required this.isLast,
    required this.onTap,
  });

  final FirstAidStep step;
  final bool isDone;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rail timeline biru vertikal (terinspirasi gambar referensi 1)
          SizedBox(
            width: 34,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isDone ? AppColors.safeGreen : AppColors.primaryBlue,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (isDone
                                ? AppColors.safeGreen
                                : AppColors.primaryBlue)
                            .withValues(alpha: 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          )
                        : Text(
                            step.number,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Kartu langkah putih dengan badge pill waktu di sudut kanan bawah (ala gambar 1)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SoftCard(
                    onTap: onTap,
                    customBorderRadius: step.number == '02'
                        ? AppSpacing.asymB
                        : AppSpacing.asymA,
                    padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
                    border: Border.all(
                      color: isDone
                          ? AppColors.safeGreen
                          : AppColors.primaryBlue.withValues(alpha: 0.18),
                      width: 1.5,
                    ),
                    color:
                        isDone ? AppColors.safeTintSoft : AppColors.pureWhite,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryText,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          step.detail,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.secondaryText,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: -9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isDone
                            ? AppColors.safeGreen
                            : AppColors.primaryText,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isDone ? 'Selesai' : step.durationBadge,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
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
  }
}
