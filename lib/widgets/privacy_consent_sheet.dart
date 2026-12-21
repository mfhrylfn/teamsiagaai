import 'dart:async';
import 'package:flutter/material.dart';
import '../services/gemini_config_service.dart';
import '../theme/app_theme.dart';

/// Menampilkan pemberitahuan privasi & persetujuan pengiriman data ke Gemini AI.
/// Saat [requireAcceptance] true (peluncuran perdana), dialog tidak bisa ditutup tanpa setuju.
Future<void> showPrivacyConsentDialog(
  BuildContext context, {
  bool requireAcceptance = false,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: !requireAcceptance,
    builder: (ctx) => PopScope(
      canPop: !requireAcceptance,
      child: AlertDialog(
        backgroundColor: AppColors.pureWhite,
        shape: const RoundedRectangleBorder(borderRadius: AppSpacing.asymPanel),
        title: const Row(
          children: [
            Icon(Icons.privacy_tip_rounded, color: AppColors.primaryBlue),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Privasi & Informasi Layanan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryText,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _ConsentPoint(
                icon: Icons.cloud_upload_rounded,
                title: 'Data yang Dikirim ke Google Gemini API',
                body:
                    'Foto kondisi luka/obat, rekaman suara panggilan live, dan keluhan teks dikirim langsung ke server Google Gemini untuk dianalisis.',
              ),
              SizedBox(height: 10),
              _ConsentPoint(
                icon: Icons.shield_outlined,
                title: 'Catatan Free Tier vs Paid Tier',
                body:
                    'Jika memakai API key gratis (free tier), input/output dapat diproses Google sesuai ketentuan layanannya. Gunakan API key berbayar bila menangani data sensitif.',
              ),
              SizedBox(height: 10),
              _ConsentPoint(
                icon: Icons.medical_services_outlined,
                title: 'Bukan Pengganti Tenaga Medis',
                body:
                    'Aku bantu, tapi aku bukan pengganti dokter atau tenaga medis profesional. Pada kondisi darurat, segera hubungi 112.',
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                if (requireAcceptance) {
                  unawaited(GeminiConfigService.instance.acceptPrivacyConsent());
                }
                Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: AppColors.pureWhite,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.asymA,
                ),
              ),
              child: Text(
                requireAcceptance ? 'Saya Mengerti & Setuju' : 'Tutup',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ConsentPoint extends StatelessWidget {
  const _ConsentPoint({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.skyMist,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.softDivider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: AppColors.primaryBlueDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.2,
                    color: AppColors.secondaryText,
                    height: 1.4,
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
