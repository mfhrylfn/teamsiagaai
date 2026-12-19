import 'dart:async';
import 'dart:ui';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../models/first_aid_data.dart';
import '../theme/app_theme.dart';
import '../widgets/live_camera_view.dart';
import '../widgets/organic_waves.dart';
import 'triage_result_screen.dart';

class LiveAiCallScreen extends StatefulWidget {
  const LiveAiCallScreen({super.key});

  @override
  State<LiveAiCallScreen> createState() => _LiveAiCallScreenState();
}

class _LiveAiCallScreenState extends State<LiveAiCallScreen> {
  bool _isMuted = false;
  bool _isFrontCamera = false;
  int _captionIndex = 0;
  int _elapsedSeconds = 12;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSeconds++;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _nextCaption() {
    setState(() {
      _captionIndex =
          (_captionIndex + 1) % FirstAidRepository.liveCallCaptions.length;
    });
  }

  void _endCallAndShowResult() {
    _timer?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const TriageResultScreen(
          scenario: FirstAidRepository.defaultBurnScenario,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final currentCaption = FirstAidRepository.liveCallCaptions[_captionIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF071929),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Kamera langsung full-screen (menggunakan plugin camera)
          LiveCameraView(
            lensDirection: _isFrontCamera
                ? CameraLensDirection.front
                : CameraLensDirection.back,
            enableAudio: !_isMuted,
            fallbackLabel: 'Menyalakan kamera panggilan AI...',
          ),

          // 2. Reticle pemantauan halus di tengah
          Center(
            child: IgnorePointer(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _isFrontCamera
                            ? 'Kamera Depan Aktif'
                            : 'Arahkan ke Luka / Kondisi Korban',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Header Wave Overlay gelap-biru transparan
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipPath(
              clipper: const HeaderWaveClipper(waveDepth: 28),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  topPadding + 10,
                  16,
                  42,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF02263F).withValues(alpha: 0.88),
                      AppColors.primaryBlue.withValues(alpha: 0.56),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Tombol kembali ringkas
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                        // Floating pill: AI MENDENGARKAN...
                        Flexible(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SoundwaveVisualizer(
                                  color: _isMuted
                                      ? Colors.white54
                                      : const Color(0xFF5EEAD4),
                                  height: 18,
                                  isActive: !_isMuted,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    _isMuted
                                        ? 'MIKROFON BISU'
                                        : 'AI MENDENGARKAN...',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Timer Panggilan
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.32),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _formatDuration(_elapsedSeconds),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Badge status triase ringkas
                    GestureDetector(
                      onTap: _endCallAndShowResult,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cautionAmber.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: const Color(0xFFFCD34D),
                            width: 1.2,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PulsingDot(color: Color(0xFFFBBF24), size: 6),
                            SizedBox(width: 6),
                            Text(
                              'Triase: Sedang Dianalisis',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFFEF3C7),
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: Color(0xFFFEF3C7),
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

          // 4. Kartu Caption Mengambang (Frosted Glass) + Bottom Organic Wave Dock
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Frosted Glass Caption Card (Asymmetric Shape)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: ClipRRect(
                    borderRadius: AppSpacing.asymPanel,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF0B253A).withValues(alpha: 0.72),
                          borderRadius: AppSpacing.asymPanel,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                            width: 1.4,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryTeal
                                              .withValues(alpha: 0.35),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.volume_up_rounded,
                                          color: Color(0xFF5EEAD4),
                                          size: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Flexible(
                                        child: Text(
                                          'Instruksi AI Langsung',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF99F6E4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: _nextCaption,
                                  borderRadius: BorderRadius.circular(999),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    child: Text(
                                      'Berikutnya ›',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white
                                            .withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              child: Text(
                                currentCaption,
                                key: ValueKey(_captionIndex),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.pureWhite,
                                  height: 1.45,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Pintasan cepat ke hasil lengkap
                            Align(
                              alignment: Alignment.centerRight,
                              child: InkWell(
                                onTap: _endCallAndShowResult,
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.28),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Lihat Hasil Pertolongan',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Bottom Organic Wave Dock dengan 4 Kontrol Besar
                ClipPath(
                  clipper: const BottomWaveClipper(archHeight: 22),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      30,
                      16,
                      bottomPadding > 0 ? bottomPadding + 10 : 18,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF062C49).withValues(alpha: 0.92),
                          const Color(0xFF021A2D).withValues(alpha: 0.98),
                        ],
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _CallControlButton(
                          icon: _isMuted
                              ? Icons.mic_off_rounded
                              : Icons.mic_rounded,
                          label: _isMuted ? 'Bisu' : 'Mute',
                          backgroundColor: _isMuted
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.16),
                          iconColor: _isMuted
                              ? AppColors.primaryText
                              : AppColors.pureWhite,
                          onTap: () => setState(() => _isMuted = !_isMuted),
                        ),
                        _CallControlButton(
                          icon: Icons.flip_camera_ios_rounded,
                          label: 'Kamera',
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.16),
                          iconColor: AppColors.pureWhite,
                          onTap: () =>
                              setState(() => _isFrontCamera = !_isFrontCamera),
                        ),
                        _CallControlButton(
                          icon: Icons.close_rounded,
                          label: 'Akhiri',
                          size: 68,
                          iconSize: 32,
                          backgroundColor: AppColors.emergencyRed,
                          iconColor: AppColors.pureWhite,
                          glowColor: AppColors.emergencyRed,
                          onTap: _endCallAndShowResult,
                        ),
                        _CallControlButton(
                          icon: Icons.phone_in_talk_rounded,
                          label: '112',
                          backgroundColor:
                              AppColors.emergencyRed.withValues(alpha: 0.24),
                          iconColor: const Color(0xFFFCA5A5),
                          borderColor:
                              AppColors.emergencyRed.withValues(alpha: 0.65),
                          onTap: () => showEmergencyCallSheet(context),
                        ),
                      ],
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

class _CallControlButton extends StatelessWidget {
  const _CallControlButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
    this.size = 58,
    this.iconSize = 26,
    this.borderColor,
    this.glowColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color? borderColor;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              border: borderColor != null
                  ? Border.all(color: borderColor!, width: 1.5)
                  : Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1,
                    ),
              boxShadow: glowColor != null
                  ? [
                      BoxShadow(
                        color: glowColor!.withValues(alpha: 0.45),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Icon(icon, color: iconColor, size: iconSize),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
