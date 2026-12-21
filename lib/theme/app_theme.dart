import 'package:flutter/material.dart';

/// Sistem desain "Calm Clinical Urgency" untuk aplikasi **Aku Bantu**.
class AppColors {
  AppColors._();

  // Brand & Primary Palette (#086A9F, #1599CE, #78C7E8, #D9EEF6)
  static const Color deepBlue = Color(0xFF086A9F);
  static const Color cyanBlue = Color(0xFF1599CE);
  static const Color softBlue = Color(0xFF78C7E8);
  static const Color iceBlue = Color(0xFFD9EEF6);

  static const Color primaryBlue = cyanBlue;
  static const Color primaryBlueDark = deepBlue;
  static const Color primaryBlueBright = softBlue;
  static const Color primaryTeal = Color(0xFF0B8793);

  // Surfaces & Background
  static const Color skyMist = Color(0xFFF2F9FC);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color softDivider = Color(0xFFE2E8F0);
  static const Color lightSlateBg = Color(0xFFF8FAFC);

  // Typography
  static const Color primaryText = Color(0xFF0F172A); // Deep Navy Charcoal
  static const Color secondaryText = Color(0xFF475569); // Muted Slate
  static const Color tertiaryText = Color(0xFF64748B);

  // Emergency / Triage Red
  static const Color emergencyRed = Color(0xFFDC2626);
  static const Color emergencyRedDark = Color(0xFFB91C1C);
  static const Color emergencyTint = Color(0xFFFEF2F2);
  static const Color emergencyBorder = Color(0xFFFECACA);

  // Caution / Triage Yellow
  static const Color cautionAmber = Color(0xFFD97706);
  static const Color cautionTint = Color(0xFFFFFBEB);
  static const Color cautionBorder = Color(0xFFFDE68A);

  // Safe / Triage Green
  static const Color safeGreen = Color(0xFF16A34A);
  static const Color safeGreenBright = Color(0xFF22C55E);
  static const Color safeTint = Color(0xFFDCFCE7); // Kartu Cek Obat (OCR)
  static const Color safeTintSoft = Color(0xFFF0FDF4);
  static const Color safeBorder = Color(0xFFBBF7D0);

  // Feature Tints
  static const Color featureBlueTint = iceBlue; // Foto Luka / Gejala

  // Gradients
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      deepBlue,
      cyanBlue,
      Color(0xFF1AA7D9),
    ],
  );

  static const LinearGradient emergencyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFEF4444),
      Color(0xFFDC2626),
      Color(0xFFB91C1C),
    ],
  );
}

class AppSpacing {
  AppSpacing._();

  static const double minTouchTarget = 56.0;
  static const double radiusCard = 24.0;
  static const double radiusButton = 16.0;
  static const double screenPadding = 20.0;

  /// Sudut kartu asimetris condong kiri-atas & kanan-bawah (ala gambar referensi)
  static const BorderRadius asymA = BorderRadius.only(
    topLeft: Radius.circular(30),
    topRight: Radius.circular(10),
    bottomLeft: Radius.circular(12),
    bottomRight: Radius.circular(30),
  );

  /// Sudut kartu asimetris condong kanan-atas & kiri-bawah (berlawanan)
  static const BorderRadius asymB = BorderRadius.only(
    topLeft: Radius.circular(10),
    topRight: Radius.circular(30),
    bottomLeft: Radius.circular(30),
    bottomRight: Radius.circular(12),
  );

  /// Sudut lembut asimetris untuk panel besar
  static const BorderRadius asymPanel = BorderRadius.only(
    topLeft: Radius.circular(34),
    topRight: Radius.circular(14),
    bottomLeft: Radius.circular(22),
    bottomRight: Radius.circular(34),
  );
}

class AppShadows {
  AppShadows._();

  static List<BoxShadow> softCard = [
    BoxShadow(
      color: const Color(0xFF0284C7).withValues(alpha: 0.10),
      blurRadius: 24,
      spreadRadius: 0,
      offset: const Offset(0, 10),
    ),
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> elevatedHero = [
    BoxShadow(
      color: const Color(0xFF0284C7).withValues(alpha: 0.22),
      blurRadius: 28,
      spreadRadius: -2,
      offset: const Offset(0, 14),
    ),
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> emergencyButton = [
    BoxShadow(
      color: const Color(0xFFDC2626).withValues(alpha: 0.32),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.skyMist,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primaryBlue,
      primary: AppColors.primaryBlue,
      secondary: AppColors.primaryTeal,
      error: AppColors.emergencyRed,
      surface: AppColors.pureWhite,
    ),
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppColors.primaryText,
        letterSpacing: -0.4,
        height: 1.25,
      ),
      headlineSmall: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.primaryText,
        letterSpacing: -0.3,
        height: 1.25,
      ),
      titleLarge: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.primaryText,
        letterSpacing: -0.2,
        height: 1.3,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.primaryText,
        height: 1.35,
      ),
      bodyLarge: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.primaryText,
        height: 1.5,
      ),
      bodyMedium: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: AppColors.secondaryText,
        height: 1.5,
      ),
      labelLarge: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      labelSmall: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.secondaryText,
        letterSpacing: 0.2,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.pureWhite,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primaryText,
      contentTextStyle: const TextStyle(
        color: AppColors.pureWhite,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.skyMist,
      hintStyle: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: AppColors.cyanBlue.withValues(alpha: 0.58),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: AppSpacing.asymA,
        borderSide: BorderSide(
          color: AppColors.cyanBlue.withValues(alpha: 0.35),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppSpacing.asymA,
        borderSide: BorderSide(
          color: AppColors.cyanBlue.withValues(alpha: 0.30),
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppSpacing.asymA,
        borderSide: BorderSide(color: AppColors.cyanBlue, width: 1.8),
      ),
    ),
  );
}
