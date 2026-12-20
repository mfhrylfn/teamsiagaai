import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aku_bantu/services/gemini_api_service.dart';
import 'package:aku_bantu/services/gemini_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

// Opt in with GEMINI_REAL_DIAGNOSTICS=1. This sends synthetic data to Gemini
// and may consume API quota. No credentials or image contents are printed.
class _DiagnosticClient extends http.BaseClient {
  _DiagnosticClient(this.sanitize);

  final String Function(String) sanitize;
  final http.Client _inner = http.Client();
  String probe = '';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    String? model;
    if (request is http.Request) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      model = body['model']?.toString();
    }
    final response = await _inner.send(request);
    stdout.writeln('$probe | $model | HTTP ${response.statusCode}');
    if (response.statusCode < 400) return response;

    final bytes = await response.stream.toBytes();
    try {
      final body = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final error = body['error'];
      if (error is Map && error['message'] != null) {
        stdout.writeln('$probe | ${sanitize(error['message'].toString())}');
      }
    } catch (_) {}
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}

class _DirectHttpOverrides extends HttpOverrides {}

void main() {
  final enabled = Platform.environment['GEMINI_REAL_DIAGNOSTICS'] == '1';
  test(
    'Gemini real API: key, medicine OCR and live summary',
    () async {
      var key = Platform.environment['GEMINI_API_KEY']?.trim() ?? '';
      if (key.isEmpty) {
        final properties = File('android/local.properties').readAsLinesSync();
        final keyPattern = RegExp(r'^\s*GEMINI_API_KEY\s*[:=]\s*(.+?)\s*$');
        for (final line in properties) {
          final match = keyPattern.firstMatch(line);
          if (match != null) key = match.group(1)!.trim();
        }
      }
      if (key.isEmpty) fail('GEMINI_API_KEY belum tersedia.');
      String sanitize(String text) => text.replaceAll(key, '[REDACTED]');

      GeminiConfigService.instance.resetForTest(runtimeKey: key);
      final image = File('test/fixtures/medicine_label_sample.png')
          .readAsBytesSync();
      final client = _DiagnosticClient(sanitize);
      final service = GeminiApiService(httpClient: client);
      final failures = <String>[];
      Future<void> runProbe(String name, Future<void> Function() run) async {
        client.probe = name;
        try {
          await run();
          stdout.writeln('$name | OK');
        } catch (error) {
          final message = sanitize(error.toString());
          failures.add('$name: $message');
          stdout.writeln('$name | GAGAL | $message');
        }
      }

      await HttpOverrides.runWithHttpOverrides(() async {
        await runProbe('API key', () => service.verifyApiKey(key));
        await runProbe('Obat teks', () async {
          final result = await service.analyzeMedicine(
            query: 'Parasetamol 500 mg tablet',
          );
          expect(result.name.toLowerCase(), contains('para'));
        });
        await runProbe('OCR gambar', () async {
          final result = await service.analyzeMedicine(
            imageBytes: image,
            mimeType: 'image/png',
          );
          expect(result.name.toLowerCase(), contains('para'));
        });
        const transcript = [
          'Penolong: Korban tersedak makanan dan sulit bernapas.',
          'AI: Hubungi bantuan darurat segera.',
        ];
        await runProbe('Ringkasan teks', () async {
          final result = await service.summarizeLiveCall(
            transcriptTurns: transcript,
          );
          expect(result.steps, isNotEmpty);
        });
        await runProbe('Ringkasan gambar', () async {
          final result = await service.summarizeLiveCall(
            transcriptTurns: transcript,
            latestFrameBytes: image,
          );
          expect(result.steps, isNotEmpty);
        });
      }, _DirectHttpOverrides());
      client.close();
      GeminiConfigService.instance.resetForTest();
      expect(failures, isEmpty);
    },
    skip: enabled
        ? false
        : 'Aktifkan GEMINI_REAL_DIAGNOSTICS=1 untuk uji API nyata.',
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
