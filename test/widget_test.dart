import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aku_bantu/main.dart';
import 'package:aku_bantu/services/gemini_config_service.dart';

void main() {
  setUp(() {
    GeminiConfigService.instance.resetForTest();
  });

  testWidgets(
      'Home displays Aku Bantu branding, copywriting, animated AI Call highlight, clean OCR camera, and quick guide',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 300));

    // 1. Verifikasi Rebranding, Headline, Highlight AI Call, & Disclaimer
    expect(find.text('Aku Bantu'), findsOneWidget);
    expect(find.text('24/7 SIAGA'), findsOneWidget);
    expect(find.text('Ada keadaan darurat\naku siap bantu'), findsOneWidget);
    expect(find.text('MODE PANGGILAN AI'), findsOneWidget);
    expect(find.text('Mulai Panggilan Darurat AI'), findsOneWidget);
    expect(find.text('Panduan Pertolongan Cepat'), findsOneWidget);
    expect(find.text('Catatan Kondisi Cepat'), findsOneWidget);
    expect(find.text('PANGGIL DARURAT 112'), findsOneWidget);
    expect(
      find.text('Aku bantu, tapi aku bukan pengganti tenaga medis profesional.'),
      findsOneWidget,
    );

    // 2. Uji Layar Cek Obat (OCR) — kamera bersih tanpa overlay hasil mock sebelum scan
    await tester.tap(find.text('Cek Obat\n(OCR)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Cek Obat (OCR)'), findsOneWidget);
    expect(find.text('Pindai Kemasan'), findsOneWidget);
    expect(find.text('Paracetamol 500mg'), findsNothing);

    // Kembali ke Beranda
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 3. Uji Panggilan AI — tanpa simulasi, menampilkan pesan butuh API key bila belum diatur
    await tester.tap(find.text('Mulai Panggilan Darurat AI'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Arahan Aku Bantu AI'), findsOneWidget);
    expect(find.text('Atur API Key'), findsOneWidget);

    // Kembali ke Beranda
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 4. Uji Foto Luka Kamera Langsung
    await tester.tap(find.text('Foto Luka /\nGejala'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ambil Foto & Cek AI'), findsOneWidget);

    // Kembali ke Beranda
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 5. Uji Panduan Pertolongan Cepat
    await tester.tap(find.text('Panduan Pertolongan Cepat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('TANPA INTERNET'), findsOneWidget);
  });

  testWidgets(
      'First launch shows privacy consent dialog and settings sheet masks saved key',
      (WidgetTester tester) async {
    GeminiConfigService.instance.resetForTest(
      runtimeKey: 'AIzaTestSecret1234',
      privacyAccepted: false,
    );

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Privasi & Informasi Layanan'), findsOneWidget);
    await tester.tap(find.text('Saya Mengerti & Setuju'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(GeminiConfigService.instance.hasAcceptedPrivacy, isTrue);

    await tester.tap(find.text('24/7 SIAGA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('••••1234'), findsWidgets);
    expect(find.text('AIzaTestSecret1234'), findsNothing);
  });
}
