import 'package:flutter/material.dart';
import '../models/first_aid_data.dart';
import '../theme/app_theme.dart';
import 'organic_waves.dart';

/// Hero Card Mode Panggilan AI dengan animasi subtle glow, pulse, dan animated gradient border
/// selaras dengan palet warna biru: #086A9F, #1599CE, #78C7E8, #D9EEF6.
class HeroCallCard extends StatefulWidget {
  const HeroCallCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<HeroCallCard> createState() => _HeroCallCardState();
}

class _HeroCallCardState extends State<HeroCallCard>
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
        return Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.asymPanel,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(AppColors.iceBlue, AppColors.softBlue, t)!,
                Color.lerp(AppColors.softBlue, AppColors.cyanBlue, t)!,
                Color.lerp(AppColors.cyanBlue, AppColors.deepBlue, t)!,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.cyanBlue.withValues(alpha: 0.24 + (t * 0.30)),
                blurRadius: 18.0 + (t * 14.0),
                spreadRadius: 0.5 + (t * 2.5),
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
        decoration: const BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(31),
            topRight: Radius.circular(12),
            bottomLeft: Radius.circular(19),
            bottomRight: Radius.circular(31),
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
                  colors: [AppColors.deepBlue, AppColors.cyanBlue],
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
                                  color:
                                      AppColors.iceBlue.withValues(alpha: 0.24),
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

class TwoToneActionCard extends StatelessWidget {
  const TwoToneActionCard({
    super.key,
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
        border: Border.all(color: AppColors.cyanBlue, width: 1.8),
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

class CompactTextInputCard extends StatelessWidget {
  const CompactTextInputCard({
    super.key,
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
                    color:
                        isSolidBlue ? AppColors.pureWhite : AppColors.cyanBlue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color:
                        isSolidBlue ? AppColors.deepBlue : AppColors.pureWhite,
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

class OfflineGuideBannerCard extends StatelessWidget {
  const OfflineGuideBannerCard({super.key, required this.onTap});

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

class QuickNumberTile extends StatelessWidget {
  const QuickNumberTile({
    super.key,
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
