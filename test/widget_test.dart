import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets(
      'Home displays white/blue UI with Ringkasan Darurat form, text analysis, offline guide, and camera screens',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 300));

    // Layar 1: Beranda — Form Ringkasan Darurat & fitur lengkap
    expect(find.text('aku bantu'), findsOneWidget);
    expect(find.text('24/7 SIAGA'), findsOneWidget);
    expect(find.text('Mulai Panggilan Darurat AI'), findsOneWidget);
    expect(find.text('Panduan Pertolongan Offline'), findsOneWidget);
    expect(find.text('Ringkasan Darurat'), findsOneWidget);
    expect(find.text('Nama Korban / Pelapor'), findsOneWidget);
    expect(find.text('Lokasi / Alamat Kejadian'), findsOneWidget);
    expect(find.text('PANGGIL DARURAT 112'), findsOneWidget);

    // 1. Uji Input Teks Kondisi
    await tester.tap(find.text('Input Teks\nKondisi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ceritakan Luka atau Kondisi'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).first,
      'Jari teriris pisau berdarah',
    );
    await tester.tap(find.text('Analisis Kondisi Sekarang'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Hasil Pertolongan Pertama'), findsOneWidget);
    expect(find.text('Luka Sayat & Perdarahan'), findsOneWidget);

    // Kembali 2x ke Beranda
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 2. Uji Input Teks Nama Obat + Kamera OCR
    await tester.tap(find.text('Input Teks\nNama Obat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Cek Obat (OCR)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'antasida');
    await tester.tap(find.text('Cek'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Antasida DOEN'), findsOneWidget);

    // Kembali ke Beranda
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 3. Uji Panggilan AI (mount kamera aman)
    await tester.tap(find.text('Mulai Panggilan Darurat AI'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('AI MENDENGARKAN...'), findsOneWidget);

    // Kembali ke Beranda
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 4. Uji Foto Luka Kamera Langsung
    await tester.tap(find.text('Foto Luka /\nGejala'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ambil Foto & Analisis'), findsOneWidget);

    // Kembali ke Beranda
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 5. Uji Panduan Pertolongan Offline
    await tester.tap(find.text('Panduan Pertolongan Offline'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('TANPA INTERNET'), findsOneWidget);
  });
}
