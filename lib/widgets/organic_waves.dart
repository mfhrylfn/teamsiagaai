import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/emergency_dialer.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

/// Clipper gelombang organik asimetris curam untuk bagian bawah header solid
/// (mengacu pada kedua gambar referensi).
class HeaderWaveClipper extends CustomClipper<Path> {
  const HeaderWaveClipper({this.waveDepth = 36});

  final double waveDepth;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..lineTo(0, h - waveDepth * 1.25)
      ..cubicTo(
        w * 0.24,
        h + waveDepth * 0.12,
        w * 0.56,
        h - waveDepth * 1.75,
        w * 0.80,
        h - waveDepth * 0.85,
      )
      ..quadraticBezierTo(
        w * 0.92,
        h - waveDepth * 0.40,
        w,
        h - waveDepth * 0.72,
      )
      ..lineTo(w, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant HeaderWaveClipper oldClipper) =>
      oldClipper.waveDepth != waveDepth;
}

/// Clipper lengkungan organik naik di bagian atas panel biru/merah bawah
/// (ala gambar referensi 1 — panel solid cyan dengan lengkungan halus).
class BottomWaveClipper extends CustomClipper<Path> {
  const BottomWaveClipper({this.archHeight = 26});

  final double archHeight;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, archHeight)
      ..cubicTo(
        w * 0.22,
        0,
        w * 0.42,
        archHeight * 0.20,
        w * 0.58,
        archHeight * 0.50,
      )
      ..cubicTo(
        w * 0.78,
        archHeight * 0.86,
        w * 0.90,
        0,
        w,
        archHeight * 0.36,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant BottomWaveClipper oldClipper) =>
      oldClipper.archHeight != archHeight;
}

/// Clipper kubah asimetris atas untuk panel bawah solid (ala gambar referensi 2).
class AsymmetricDomeTopClipper extends CustomClipper<Path> {
  const AsymmetricDomeTopClipper({this.heightOffset = 30});

  final double heightOffset;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0, heightOffset * 1.1)
      ..quadraticBezierTo(0, 0, w * 0.14, 0)
      ..lineTo(w * 0.54, 0)
      ..cubicTo(
        w * 0.76,
        0,
        w * 0.82,
        heightOffset * 1.05,
        w,
        heightOffset * 0.75,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
  }

  @override
  bool shouldReclip(covariant AsymmetricDomeTopClipper oldClipper) =>
      oldClipper.heightOffset != heightOffset;
}

/// Clipper lengkungan lembut melengkung mulus ke atas untuk sliding sheet OCR.
class SheetCurveClipper extends CustomClipper<Path> {
  const SheetCurveClipper({this.curveHeight = 32});

  final double curveHeight;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, curveHeight + 12)
      ..quadraticBezierTo(0, 0, 36, 0)
      ..lineTo(w * 0.56, 0)
      ..cubicTo(
        w * 0.76,
        0,
        w * 0.84,
        curveHeight * 0.65,
        w,
        curveHeight * 0.50,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant SheetCurveClipper oldClipper) =>
      oldClipper.curveHeight != curveHeight;
}

/// Dekorasi geometris & blob organik solid di dalam header berwarna
/// (titik grid, sudut melengkung putih/aksen, dan ikon medis halus ala gambar 2).
class OrganicHeaderDecorationPainter extends CustomPainter {
  const OrganicHeaderDecorationPainter({this.accentColor});

  final Color? accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final blobColor = (accentColor ?? Colors.white).withValues(alpha: 0.14);
    final strongBlobColor =
        (accentColor ?? Colors.white).withValues(alpha: 0.22);

    // Corner organic shape kanan atas (solid-feeling translucent)
    final topRightBlob = Path()
      ..moveTo(w * 0.62, 0)
      ..cubicTo(w * 0.65, h * 0.34, w * 0.84, h * 0.26, w, h * 0.50)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(topRightBlob, Paint()..color = blobColor);

    // Lingkaran dekoratif asimetris
    canvas.drawCircle(
      Offset(w * 0.10, h * 0.18),
      w * 0.16,
      Paint()..color = Colors.white.withValues(alpha: 0.10),
    );
    canvas.drawCircle(
      Offset(w * 0.88, h * 0.74),
      w * 0.13,
      Paint()..color = strongBlobColor,
    );
    canvas.drawCircle(
      Offset(w * 0.48, h * 0.14),
      w * 0.045,
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );

    // Dot grid dekoratif 2x3 di sisi kanan bawah header (ala referensi gambar 2)
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.28);
    for (int r = 0; r < 2; r++) {
      for (int c = 0; c < 4; c++) {
        canvas.drawCircle(
          Offset(w - 58 + c * 11.0, h - 78 + r * 11.0),
          2.1,
          dotPaint,
        );
      }
    }

    // Garis gelombang tegas artistik
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    final waveLine = Path()
      ..moveTo(-10, h * 0.70)
      ..cubicTo(w * 0.30, h * 0.50, w * 0.62, h * 0.94, w + 10, h * 0.60);
    canvas.drawPath(waveLine, linePaint);

    // Tanda plus tipis medis di kiri bawah area gelombang
    final plusPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.26)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final px = w * 0.80;
    final py = h * 0.34;
    canvas.drawLine(Offset(px - 6, py), Offset(px + 6, py), plusPaint);
    canvas.drawLine(Offset(px, py - 6), Offset(px, py + 6), plusPaint);
  }

  @override
  bool shouldRepaint(covariant OrganicHeaderDecorationPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

/// Dekorasi geometri halus untuk permukaan kartu berwarna solid.
class SolidCardDecorationPainter extends CustomPainter {
  const SolidCardDecorationPainter({
    this.color = Colors.white,
    this.alignLeft = false,
  });

  final Color color;
  final bool alignLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p1 = Paint()..color = color.withValues(alpha: 0.14);
    final p2 = Paint()..color = color.withValues(alpha: 0.09);

    if (alignLeft) {
      canvas.drawCircle(Offset(-w * 0.05, h * 0.92), h * 0.55, p1);
      canvas.drawCircle(Offset(w * 0.18, h * 0.10), h * 0.26, p2);
    } else {
      canvas.drawCircle(Offset(w * 1.04, h * 0.10), h * 0.58, p1);
      canvas.drawCircle(Offset(w * 0.82, h * 0.98), h * 0.32, p2);
    }
  }

  @override
  bool shouldRepaint(covariant SolidCardDecorationPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.alignLeft != alignLeft;
}

/// Logo ikon **Aku Bantu** dari aset resmi aplikasi.
class AkuBantuLogoMark extends StatelessWidget {
  const AkuBantuLogoMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(size * 0.38),
          topRight: Radius.circular(size * 0.16),
          bottomLeft: Radius.circular(size * 0.18),
          bottomRight: Radius.circular(size * 0.38),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepBlue.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Image.asset(
        'assets/images/logo_aku_bantu.png',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.favorite_rounded,
          color: AppColors.primaryBlue,
          size: size * 0.56,
        ),
      ),
    );
  }
}

/// Kartu putih elevated mendukung `BorderRadiusGeometry` asimetris.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = AppSpacing.radiusCard,
    this.customBorderRadius,
    this.color = AppColors.pureWhite,
    this.border,
    this.shadows,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final BorderRadius? customBorderRadius;
  final Color color;
  final BoxBorder? border;
  final List<BoxShadow>? shadows;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = customBorderRadius ?? BorderRadius.circular(borderRadius);
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: border,
        boxShadow: shadows ?? AppShadows.softCard,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: AppColors.primaryBlue.withValues(alpha: 0.08),
            highlightColor: AppColors.primaryBlue.withValues(alpha: 0.04),
            child: Padding(
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Visualizer gelombang suara animasi untuk status "AI MENDENGARKAN...".
class SoundwaveVisualizer extends StatefulWidget {
  const SoundwaveVisualizer({
    super.key,
    this.color = AppColors.pureWhite,
    this.barCount = 5,
    this.height = 22,
    this.isActive = true,
  });

  final Color color;
  final int barCount;
  final double height;
  final bool isActive;

  @override
  State<SoundwaveVisualizer> createState() => _SoundwaveVisualizerState();
}

class _SoundwaveVisualizerState extends State<SoundwaveVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.barCount, (index) {
              final phase = _controller.value * 2 * math.pi + index * 0.9;
              final amplitude = widget.isActive
                  ? (0.30 + 0.70 * ((math.sin(phase) + 1) / 2))
                  : 0.24;
              return Container(
                width: 3.5,
                height: widget.height * amplitude,
                margin: const EdgeInsets.symmetric(horizontal: 1.8),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

/// Indikator titik berdenyut lembut (misal untuk badge "24/7 SIAGA").
class PulsingDot extends StatefulWidget {
  const PulsingDot({
    super.key,
    required this.color,
    this.size = 8,
  });

  final Color color;
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final scale = 0.85 + 0.35 * _controller.value;
        final alpha = 0.25 + 0.45 * (1 - _controller.value);
        return SizedBox(
          width: widget.size * 2,
          height: widget.size * 2,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: scale * 1.4,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: alpha),
                  ),
                ),
              ),
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Sudut pemindai kamera hijau (scanning brackets) untuk layar Cek Obat OCR.
class ScanningBracketsPainter extends CustomPainter {
  const ScanningBracketsPainter({
    this.color = AppColors.safeGreenBright,
    this.strokeWidth = 4.0,
    this.cornerLength = 28.0,
    this.cornerRadius = 14.0,
  });

  final Color color;
  final double strokeWidth;
  final double cornerLength;
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final r = cornerRadius;
    final l = cornerLength;

    final tl = Path()
      ..moveTo(0, l)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(l, 0);
    canvas.drawPath(tl, paint);

    final tr = Path()
      ..moveTo(w - l, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, l);
    canvas.drawPath(tr, paint);

    final bl = Path()
      ..moveTo(0, h - l)
      ..lineTo(0, h - r)
      ..quadraticBezierTo(0, h, r, h)
      ..lineTo(l, h);
    canvas.drawPath(bl, paint);

    final br = Path()
      ..moveTo(w - l, h)
      ..lineTo(w - r, h)
      ..quadraticBezierTo(w, h, w, h - r)
      ..lineTo(w, h - l);
    canvas.drawPath(br, paint);
  }

  @override
  bool shouldRepaint(covariant ScanningBracketsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Dialog konfirmasi panggilan darurat (112, 119, 113) + notifikasi lokal.
Future<void> showEmergencyCallSheet(
  BuildContext context, {
  String number = '112',
  String serviceLabel = 'Layanan Darurat',
  Color accentColor = AppColors.emergencyRed,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Container(
        decoration: const BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(36),
            topRight: Radius.circular(18),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.softDivider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: AppSpacing.asymA,
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.34),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.phone_in_talk_rounded,
                  color: AppColors.pureWhite,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hubungi $serviceLabel $number?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Layanan bebas pulsa 24 jam di Indonesia. Siapkan info lokasi dan kondisi singkat korban sebelum tersambung.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.secondaryText,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.checklist_rounded,
                      color: accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sebutkan lokasi tepat, jumlah korban, dan apakah korban masih sadar/bernapas ke operator $number.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: AppSpacing.minTouchTarget,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: AppColors.pureWhite,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.asymA,
                    ),
                  ),
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    final opened = await EmergencyDialer.dial(number);
                    try {
                      await NotificationService().showNotification(
                        id: int.tryParse(number) ?? 112,
                        title: 'Panggilan $serviceLabel $number',
                        body:
                            'Tetap tenang, sampaikan lokasi dan kondisi korban ke operator $number.',
                      );
                    } catch (_) {}
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: accentColor,
                        content: Row(
                          children: [
                            const Icon(Icons.phone_forwarded_rounded,
                                color: Colors.white, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                opened
                                    ? 'Membuka panggilan ke $serviceLabel $number...'
                                    : 'Silakan hubungi $serviceLabel $number melalui aplikasi telepon Anda.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.call_rounded, size: 22),
                  label: Text(
                    'Ya, Panggil $number Sekarang',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
