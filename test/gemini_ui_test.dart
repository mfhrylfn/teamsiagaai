import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:aku_bantu/main.dart';
import 'package:aku_bantu/services/gemini_api_service.dart';
import 'package:aku_bantu/services/gemini_config_service.dart';

void main() {
  setUp(() {
    GeminiConfigService.instance.resetForTest();
    GeminiApiService.resetInstanceForTest();
  });

  tearDown(() {
    GeminiConfigService.instance.resetForTest();
    GeminiApiService.resetInstanceForTest();
  });

  testWidgets(
    'Gemini settings sheet saves API key and ConditionAnalyzer & MedicineOCR show real-time API results',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2600);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final input = body['input'];

        if (input is String && input.contains('Balas singkat')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'id': 'v1_ping',
                'status': 'completed',
                'steps': [
                  {
                    'type': 'model_output',
                    'content': [
                      {'type': 'text', 'text': 'OK'},
                    ],
                  },
                ],
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        final promptText = (input is List && input.isNotEmpty)
            ? (input.first['text']?.toString() ?? '')
            : '';

        if (promptText.contains('pertolongan pertama')) {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'id': 'v1_triage',
                'status': 'completed',
                'steps': [
                  {
                    'type': 'model_output',
                    'content': [
                      {
                        'type': 'text',
                        'text': jsonEncode({
                          'category': 'Alergi Berat',
                          'title': 'Alergi Berat Akibat Sengatan',
                          'triage': 'emergency',
                          'summary':
                              'Bibir bengkak dan sesak napas setelah disengat lebah perlu penanganan segera.',
                          'live_caption':
                              'Langsung telepon 112 dan bantu korban duduk tenang.',
                          'steps': [
                            {
                              'title': 'Telepon 112 sekarang juga.',
                              'detail': 'Sampaikan korban sesak dan bengkak.',
                              'duration_badge': 'Sekarang',
                            },
                            {
                              'title': 'Longgarkan pakaian & cek napas.',
                              'detail': 'Duduk tenang agar napas lebih lega.',
                              'duration_badge': 'Terus',
                            },
                            {
                              'title': 'Siapkan obat darurat bila korban punya.',
                              'detail': 'Gunakan sesuai petunjuk dokter.',
                              'duration_badge': 'Darurat',
                            },
                          ],
                          'do_not_list': [
                            'JANGAN beri makan atau minum saat sesak berat.',
                            'JANGAN tinggalkan korban sendirian.',
                          ],
                        }),
                      },
                    ],
                  },
                ],
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'id': 'v1_med',
              'status': 'completed',
              'steps': [
                {
                  'type': 'model_output',
                  'content': [
                    {
                      'type': 'text',
                      'text': jsonEncode({
                        'name': 'Dexamethasone 0.5mg',
                        'subtitle': 'Tablet • Obat Antiradang',
                        'drug_class': 'keras',
                        'category_label': 'Obat Keras (Merah)',
                        'indication': 'Meredakan radang dan alergi berat.',
                        'dosage': 'Harus sesuai resep dokter.',
                        'warning': 'Peringatan: Jangan diminum tanpa resep dokter.',
                        'side_effects': 'Perut perih atau nafsu makan naik.',
                        'confidence': 'AI 97%',
                      }),
                    },
                  ],
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      GeminiApiService.setInstanceForTest(
        GeminiApiService(
          httpClient: mockClient,
          configService: GeminiConfigService.instance,
        ),
      );

      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Buka Pengaturan Gemini via pill 24/7 SIAGA
      await tester.tap(find.text('24/7 SIAGA'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Integrasi Gemini AI'), findsOneWidget);

      await tester.enterText(find.byType(TextField).last, 'AIzaMockKey999');
      await tester.tap(find.text('Uji & Simpan'));
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        if (find.textContaining('Terhubung ke').evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(GeminiConfigService.instance.hasApiKey, isTrue);
      expect(find.textContaining('Terhubung ke'), findsOneWidget);

      Navigator.of(tester.element(find.text('Integrasi Gemini AI'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 2. Uji Analisis Kondisi menggunakan Gemini AI
      await tester.tap(find.text('Ketik\nKeluhan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Gemini AI Aktif • Foto & Teks'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField).first,
        'Disengat lebah lalu bibir bengkak dan sesak',
      );
      await tester.tap(find.text('Analisis Kondisi Sekarang'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Alergi Berat Akibat Sengatan'), findsOneWidget);
      expect(find.text('DARURAT — Hubungi 112 Sekarang'), findsOneWidget);
      expect(
        find.text('Hasil Analisis Aku Bantu AI • Alergi Berat'),
        findsOneWidget,
      );

      // Kembali ke Beranda
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // 3. Uji Cek Obat (OCR) — hasil muncul di modal bottom sheet setelah pencarian API selesai
      await tester.tap(find.text('Ketik\nNama Obat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextField).first, 'Dexamethasone');
      await tester.tap(find.text('Cek'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Dexamethasone 0.5mg'), findsOneWidget);
      expect(find.text('Obat Keras (Merah)'), findsOneWidget);
      expect(find.text('AI 97%'), findsOneWidget);
      expect(find.text('Pindai Obat Lain'), findsOneWidget);
    },
  );
}
