import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/first_aid_data.dart';
import 'gemini_config_service.dart';
import 'gemini_prompts.dart';

class GeminiApiException implements Exception {
  const GeminiApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  String get displayMessage {
    if (statusCode != null && !message.contains('HTTP ')) {
      return '$message (HTTP $statusCode)';
    }
    return message;
  }

  @override
  String toString() => statusCode != null
      ? 'GeminiApiException($statusCode): $message'
      : 'GeminiApiException: $message';
}

/// Layanan klien REST untuk Gemini Interactions API lintas platform (Android & Web).
///
/// Pembagian beban model:
/// - `gemini-3.5-flash-lite`: analisis kondisi cepat, form darurat, & verifikasi API.
/// - `gemini-3.8-flash`: OCR kemasan obat & ringkasan konteks medis pasca-live
///   (dengan fallback otomatis ke `gemini-3.5-flash-lite` bila terjadi 429/503).
class GeminiApiService {
  GeminiApiService({
    this._httpClient,
    GeminiConfigService? configService,
  }) : _config = configService ?? GeminiConfigService.instance;

  static GeminiApiService instance = GeminiApiService();

  @visibleForTesting
  static void setInstanceForTest(GeminiApiService service) {
    instance = service;
  }

  @visibleForTesting
  static void resetInstanceForTest() {
    instance = GeminiApiService();
  }

  http.Client? _httpClient;
  final GeminiConfigService _config;

  http.Client get _client => _httpClient ??= http.Client();

  static const Duration _defaultTimeout = Duration(seconds: 35);

  bool get isConfigured => _config.hasApiKey;

  /// Menganalisis kondisi/luka pengguna menggunakan model cepat (`gemini-3.5-flash-lite`).
  Future<FirstAidScenario> analyzeCondition({
    String? text,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
    String? capturedImagePath,
  }) async {
    final trimmedText = text?.trim() ?? '';
    if (trimmedText.isEmpty && (imageBytes == null || imageBytes.isEmpty)) {
      throw const GeminiApiException(
        'Ceritakan keluhan atau ambil foto kondisi terlebih dahulu.',
      );
    }

    final prompt = trimmedText.isNotEmpty
        ? 'Nilai kondisi pertolongan pertama berdasarkan keluhan berikut:\nKeluhan pengguna: "$trimmedText"'
        : 'Nilai kondisi pertolongan pertama dari foto luka/gejala berikut dengan hati-hati.';

    final inputItems = _buildMultimodalInput(
      prompt: prompt,
      imageBytes: imageBytes,
      mimeType: mimeType,
    );

    final jsonResult = await _createStructuredInteraction(
      model: GeminiConfigService.fastModel,
      fallbackModel: GeminiConfigService.accurateModel,
      thinkingLevel: 'minimal',
      systemInstruction: GeminiPrompts.firstAidSystemInstruction,
      input: inputItems,
      schema: GeminiPrompts.firstAidResponseSchema,
    );

    return FirstAidScenario.fromGeminiJson(
      jsonResult,
      capturedImagePath: capturedImagePath,
    );
  }

  /// Mengenali kemasan obat (OCR) atau mencari info obat memakai model akurat (`gemini-3.8-flash`).
  Future<MedicineInfo> analyzeMedicine({
    String? query,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
  }) async {
    final trimmedQuery = query?.trim() ?? '';
    if (trimmedQuery.isEmpty && (imageBytes == null || imageBytes.isEmpty)) {
      throw const GeminiApiException(
        'Foto kemasan obat atau ketik nama obat terlebih dahulu.',
      );
    }

    final prompt = StringBuffer(
      'Identifikasi informasi obat berikut untuk pengguna di Indonesia dan kembalikan JSON sesuai skema.',
    );
    if (imageBytes != null && imageBytes.isNotEmpty) {
      prompt.write(
        '\nBaca teks nama obat, dosis (mg/ml), bentuk sediaan, dan logo golongan pada foto kemasan/strip obat ini dengan teliti.',
      );
    }
    if (trimmedQuery.isNotEmpty) {
      prompt.write('\nNama obat / kata kunci pengguna: "$trimmedQuery"');
    }

    final inputItems = _buildMultimodalInput(
      prompt: prompt.toString(),
      imageBytes: imageBytes,
      mimeType: mimeType,
    );

    final jsonResult = await _createStructuredInteraction(
      model: GeminiConfigService.fastModel,
      fallbackModel: GeminiConfigService.accurateModel,
      thinkingLevel: 'low',
      systemInstruction: GeminiPrompts.medicineSystemInstruction,
      input: inputItems,
      schema: GeminiPrompts.medicineResponseSchema,
    );

    return MedicineInfo.fromGeminiJson(jsonResult);
  }

  /// Merangkum konteks diagnosa & percakapan sesi Live memakai model akurat (`gemini-3.8-flash`).
  Future<FirstAidScenario> summarizeLiveCall({
    required List<String> transcriptTurns,
    Uint8List? latestFrameBytes,
    String? capturedImagePath,
  }) async {
    final cleanedTurns =
        transcriptTurns.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    if (cleanedTurns.isEmpty &&
        (latestFrameBytes == null || latestFrameBytes.isEmpty)) {
      throw const GeminiApiException(
        'Belum ada percakapan atau gambar yang terekam pada sesi panggilan untuk dirangkum.',
      );
    }

    final transcriptText = cleanedTurns.isEmpty
        ? '(Tidak ada teks percakapan yang terekam; evaluasi dari gambar kamera terakhir yang dikirim selama panggilan.)'
        : cleanedTurns.join('\n');

    final prompt = '''
Berikut adalah catatan transkrip lengkap dari sesi Panggilan Darurat Live antara penolong dan Aku Bantu AI:

--- TRANSKRIP SESI LIVE ---
$transcriptText
--- AKHIR TRANSKRIP ---

Instruksi:
1. Rangkum kondisi utama, gejala, dan tingkat triase SESUAI dengan masalah yang benar-benar dibahas pada transkrip di atas (dan foto kamera terakhir jika terlampir).
2. Jangan menyimpang ke kondisi lain yang tidak ada dalam transkrip.
3. Susun 3–5 langkah pertolongan lanjutan serta larangan yang relevan dengan kondisi tersebut menggunakan bahasa Indonesia yang santai dan jelas.
''';

    final mimeType = latestFrameBytes != null && latestFrameBytes.isNotEmpty
        ? detectImageMimeType(latestFrameBytes)
        : 'image/jpeg';
    final inputItems = _buildMultimodalInput(
      prompt: prompt,
      imageBytes: latestFrameBytes,
      mimeType: mimeType,
    );

    Map<String, dynamic> jsonResult;
    var usedWithoutFrame = false;
    try {
      jsonResult = await _createStructuredInteraction(
        model: GeminiConfigService.fastModel,
        fallbackModel: GeminiConfigService.accurateModel,
        thinkingLevel: 'low',
        systemInstruction: GeminiPrompts.postLiveSummarySystemInstruction,
        input: inputItems,
        schema: GeminiPrompts.firstAidResponseSchema,
      );
    } on GeminiApiException catch (e) {
      final hasImage =
          latestFrameBytes != null && latestFrameBytes.isNotEmpty;
      if (hasImage && _isFallbackEligible(e)) {
        usedWithoutFrame = true;
        jsonResult = await _createStructuredInteraction(
          model: GeminiConfigService.fastModel,
          thinkingLevel: 'low',
          systemInstruction: GeminiPrompts.postLiveSummarySystemInstruction,
          input: _buildMultimodalInput(prompt: prompt),
          schema: GeminiPrompts.firstAidResponseSchema,
        );
      } else {
        rethrow;
      }
    }

    if (usedWithoutFrame) {
      final existingSummary =
          (jsonResult['summary'] as String?)?.trim() ?? '';
      jsonResult['summary'] = existingSummary.isEmpty
          ? 'Ringkasan dibuat tanpa foto terakhir karena kendala jaringan.'
          : '$existingSummary (Ringkasan dibuat tanpa foto terakhir karena kendala jaringan.)';
    }

    return FirstAidScenario.fromGeminiJson(
      jsonResult,
      capturedImagePath: capturedImagePath,
    );
  }

  /// Menguji konektivitas & validitas API key dengan model ringan (`gemini-3.5-flash-lite`).
  Future<void> verifyApiKey(String candidateKey) async {
    final key = candidateKey.trim();
    if (key.isEmpty && !_config.isUsingProxy) {
      throw const GeminiApiException('API key tidak boleh kosong.');
    }

    await _postInteraction(
      apiKey: key,
      body: {
        'model': GeminiConfigService.fastModel,
        'input': 'Balas singkat: OK',
        'generation_config': {'thinking_level': 'minimal'},
        'store': false,
      },
    );
  }

  List<Map<String, dynamic>> _buildMultimodalInput({
    required String prompt,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
  }) {
    return [
      {'type': 'text', 'text': prompt},
      if (imageBytes != null && imageBytes.isNotEmpty)
        {
          'type': 'image',
          'data': base64Encode(imageBytes),
          'mime_type': mimeType,
        },
    ];
  }

  Future<Map<String, dynamic>> _createStructuredInteraction({
    required String model,
    String? fallbackModel,
    required String thinkingLevel,
    required String systemInstruction,
    required List<Map<String, dynamic>> input,
    required Map<String, dynamic> schema,
  }) async {
    if (!_config.hasApiKey) {
      throw const GeminiApiException(
        'Gemini API Key belum diatur. Ketuk ikon AI / 24/7 SIAGA untuk mengaturnya.',
      );
    }

    Map<String, dynamic> buildRequestBody(String targetModel) {
      final effectiveThinking =
          (targetModel == GeminiConfigService.accurateModel &&
                  thinkingLevel == 'minimal')
              ? 'low'
              : thinkingLevel;
      return {
        'model': targetModel,
        'system_instruction': systemInstruction,
        'input': input,
        'generation_config': {
          'thinking_level': effectiveThinking,
        },
        'response_format': {
          'type': 'text',
          'mime_type': 'application/json',
          'schema': schema,
        },
        'store': false,
      };
    }

    late final Map<String, dynamic> payload;
    try {
      payload = await _postInteraction(
        apiKey: _config.apiKey,
        body: buildRequestBody(model),
      );
    } on GeminiApiException catch (e) {
      if (_isFallbackEligible(e) &&
          fallbackModel != null &&
          fallbackModel != model) {
        try {
          payload = await _postInteraction(
            apiKey: _config.apiKey,
            body: buildRequestBody(fallbackModel),
          );
        } on GeminiApiException catch (fallbackError) {
          if (_isFallbackEligible(fallbackError)) {
            payload = await _postInteraction(
              apiKey: _config.apiKey,
              body: buildRequestBody(model),
            );
          } else {
            rethrow;
          }
        }
      } else {
        rethrow;
      }
    }

    final rawText = extractOutputText(payload);
    if (rawText == null || rawText.trim().isEmpty) {
      throw const GeminiApiException(
        'Respons Gemini tidak memuat teks output terstruktur.',
      );
    }

    final normalized = stripMarkdownJsonFence(rawText);
    try {
      final decoded = jsonDecode(normalized);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const GeminiApiException('Format JSON respons tidak valid.');
    } on FormatException catch (e) {
      throw GeminiApiException('Gagal mem-parsing JSON dari Gemini: ${e.message}');
    }
  }

  bool _isFallbackEligible(GeminiApiException e) {
    final lower = e.message.toLowerCase();
    return e.statusCode == 404 ||
        e.statusCode == 429 ||
        (e.statusCode != null && e.statusCode! >= 500) ||
        lower.contains('high demand') ||
        lower.contains('unavailable') ||
        lower.contains('not found') ||
        (e.statusCode == null &&
            (lower.contains('timeout') ||
                lower.contains('timed out') ||
                lower.contains('connection reset')));
  }

  /// Mendeteksi MIME type gambar dari header bytes (JPEG/PNG/WebP).
  static String detectImageMimeType(Uint8List bytes, {String? fallback}) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (fallback != null && fallback.startsWith('image/')) {
      return fallback;
    }
    return 'image/jpeg';
  }

  Future<Map<String, dynamic>> _postInteraction({
    required String apiKey,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse(_config.interactionsEndpoint);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (apiKey.isNotEmpty) 'x-goog-api-key': apiKey,
      if (!kIsWeb) 'Api-Revision': GeminiConfigService.apiRevisionHeader,
    };

    late final http.Response response;
    try {
      response = await _client
          .post(uri, headers: headers, body: jsonEncode(body))
          .timeout(_defaultTimeout);
    } catch (e) {
      throw GeminiApiException('Gagal terhubung ke Gemini API: $e');
    }

    Map<String, dynamic>? decoded;
    try {
      final raw = jsonDecode(utf8.decode(response.bodyBytes));
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    } catch (_) {}

    if (response.statusCode >= 400) {
      final errorMessage = _extractErrorMessage(decoded) ??
          'Permintaan Gemini API gagal (HTTP ${response.statusCode}).';
      throw GeminiApiException(errorMessage, statusCode: response.statusCode);
    }

    if (decoded == null) {
      throw const GeminiApiException('Respons server Gemini bukan JSON valid.');
    }

    final status = decoded['status']?.toString();
    if (status == 'failed' || status == 'cancelled') {
      final errorMessage = _extractErrorMessage(decoded) ??
          'Interaksi Gemini berakhir dengan status "$status".';
      throw GeminiApiException(errorMessage);
    }

    return decoded;
  }

  static String? _extractErrorMessage(Map<String, dynamic>? payload) {
    if (payload == null) return null;
    final error = payload['error'];
    if (error is Map && error['message'] != null) {
      return error['message'].toString();
    }
    final errors = payload['errors'];
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      if (first is Map && first['message'] != null) {
        return first['message'].toString();
      }
      if (first != null) return first.toString();
    }
    return null;
  }

  @visibleForTesting
  static String? extractOutputText(Map<String, dynamic> payload) {
    final steps = payload['steps'];
    if (steps is! List) return null;

    String? lastModelOutput;
    for (final step in steps) {
      if (step is! Map || step['type'] != 'model_output') continue;
      final content = step['content'];
      if (content is! List) continue;
      final buffer = StringBuffer();
      for (final item in content) {
        if (item is Map && item['type'] == 'text') {
          final text = item['text'];
          if (text is String && text.isNotEmpty) {
            buffer.write(text);
          }
        }
      }
      if (buffer.isNotEmpty) {
        lastModelOutput = buffer.toString();
      }
    }
    return lastModelOutput;
  }

  @visibleForTesting
  static String stripMarkdownJsonFence(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      if (firstNewline != -1) {
        trimmed = trimmed.substring(firstNewline + 1);
      }
      if (trimmed.endsWith('```')) {
        trimmed = trimmed.substring(0, trimmed.length - 3);
      }
    }
    return trimmed.trim();
  }
}
