import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/first_aid_data.dart';
import 'gemini_config_service.dart';

class GeminiApiException implements Exception {
  const GeminiApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  String get displayMessage =>
      statusCode == null ? message : 'Gemini (HTTP $statusCode): $message';

  @override
  String toString() => statusCode != null
      ? 'GeminiApiException($statusCode): $message'
      : 'GeminiApiException: $message';
}

/// Layanan klien REST untuk Gemini Interactions API lintas platform (Android & Web).
///
/// Pembagian beban model untuk efisiensi kuota & stabilitas di Google AI Studio:
/// - `gemini-3.5-flash-lite`: analisis kondisi cepat, form darurat, & verifikasi API.
/// OCR dan ringkasan juga memakai model cepat. Model Flash digunakan sebagai
/// cadangan jika model utama tidak tersedia.
class GeminiApiService {
  GeminiApiService({this._httpClient, GeminiConfigService? configService})
    : _config = configService ?? GeminiConfigService.instance;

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

  static const String _firstAidSystemInstruction = '''
Kamu adalah "Aku Bantu", asisten pertolongan pertama darurat berbahasa Indonesia yang tenang, ramah, lugas, dan mudah dipahami orang awam saat panik.
Tugasmu menilai kondisi korban dari cerita teks dan/atau foto luka/gejala, lalu membuat panduan pertolongan pertama yang praktis dan aman.

Aturan wajib:
1. Selalu utamakan keselamatan: kalau ada tanda bahaya (nyeri dada, sesak napas berat, pingsan/tidak sadar, darah mengalir deras tidak berhenti, luka bakar luas/di wajah/listrik/kimia, alergi berat/bengkak wajah, kejang, atau cedera kepala/leher), wajib set "triage" ke "emergency".
2. Gunakan bahasa Indonesia sehari-hari yang santai, jelas, dan langsung ke tindakan (hindari istilah medis kaku seperti "kompresi", "resusitasi", "dicurigai derajat", "aktivasi", dll — jelaskan dengan bahasa sederhana seperti "tekan dada", "luka bakar melepuh", "hubungi 112").
3. Berikan 3 sampai 5 langkah paling penting secara urut, dengan label waktu/tindakan singkat di "duration_badge".
4. Sertakan minimal 2 larangan jelas ("do_not_list") yang diawali kata "JANGAN".
5. Jangan memvonis penyakit secara pasti; tetap arahkan ke 112 atau dokter bila gejala berat atau tidak membaik.
''';

  static const String _postLiveSummarySystemInstruction = '''
Kamu adalah "Aku Bantu", asisten perangkum medis pasca-sesi Panggilan Darurat Live.
Tugasmu membuat ringkasan pertolongan pertama terstruktur yang 100% berakar pada transkrip percakapan dan konteks visual (jika ada) selama sesi Live berlangsung.

Aturan keras akurasi ringkasan pasca-live:
1. DILARANG mengarang skenario umum yang tidak pernah dibahas di transkrip (misal mengarang luka bakar bila transkrip membahas tersedak, pingsan, luka sayat, atau sesak napas).
2. Ekstrak keluhan utama, bagian tubuh, kondisi kesadaran, dugaan awal, dan saran yang sudah disampaikan selama sesi Live ke dalam JSON ringkasan.
3. Jika ada tanda darurat yang muncul dalam percakapan, wajib set "triage" ke "emergency".
4. Gunakan bahasa Indonesia yang santai, jelas, empatik, dan gampang diikuti oleh orang awam.
5. Jika transkrip sangat singkat, tetap rangkum apa adanya sesuai konteks yang terekam dan berikan langkah pengecekan awal yang relevan.
''';

  static const String _medicineSystemInstruction = '''
Kamu adalah asisten farmasi "Aku Bantu" untuk fitur Cek Obat (OCR).
Tugasmu membaca nama obat, dosis, bentuk obat, dan golongan obat dari foto kemasan/strip obat dan/atau nama obat yang diketik pengguna.

Aturan wajib:
1. Tentukan "drug_class" sesuai golongan obat BPOM Indonesia:
   - "bebas" untuk Obat Bebas (lingkaran hijau)
   - "bebas_terbatas" untuk Obat Bebas Terbatas (lingkaran biru)
   - "keras" untuk Obat Keras / Antibiotik / Wajib Resep (lingkaran merah K)
   - "perlu_verifikasi" jika tulisan kemasan buram, terpotong, atau tidak yakin.
2. Jangan menebak nama obat jika foto tidak terbaca jelas — jujur nyatakan tidak terbaca jelas di "name"/"warning" dan sarankan foto ulang atau tanyakan ke apoteker.
3. Jelaskan kegunaan utama, aturan pakai umum, peringatan penting, dan efek samping dengan bahasa Indonesia sehari-hari yang mudah dimengerti.
''';

  static final Map<String, dynamic> _firstAidResponseSchema = {
    'type': 'object',
    'properties': {
      'category': {
        'type': 'string',
        'description': 'Kategori singkat kondisi, misal Luka Bakar, Luka Sayat, Tersedak, Pingsan, Darurat.',
      },
      'title': {
        'type': 'string',
        'description': 'Judul kondisi yang jelas dalam bahasa Indonesia awam.',
      },
      'triage': {
        'type': 'string',
        'enum': ['safe', 'caution', 'emergency'],
        'description': 'Tingkat urgensi: safe (Aman), caution (Waspada), atau emergency (Darurat).',
      },
      'summary': {
        'type': 'string',
        'description': 'Ringkasan 1-2 kalimat mengenai kondisi yang dibahas/terlihat dan tingkat urgensinya.',
      },
      'live_caption': {
        'type': 'string',
        'description': 'Satu kalimat instruksi suara singkat yang menenangkan.',
      },
      'steps': {
        'type': 'array',
        'description': 'Tiga sampai lima langkah pertolongan yang relevan.',
        'minItems': 3,
        'maxItems': 5,
        'items': {
          'type': 'object',
          'properties': {
            'title': {
              'type': 'string',
              'description': 'Langkah tindakan utama yang singkat dan jelas.',
            },
            'detail': {
              'type': 'string',
              'description':
                  'Cara melakukan langkah ini dengan bahasa santai dan lugas.',
            },
            'duration_badge': {
              'type': 'string',
              'description': 'Label singkat waktu/prioritas, misal "15 Menit", "Segera", "5 Menit", "Sekarang".',
            },
          },
          'required': ['title', 'detail', 'duration_badge'],
        },
      },
      'do_not_list': {
        'type': 'array',
        'description': 'Dua sampai empat larangan yang relevan.',
        'minItems': 2,
        'maxItems': 4,
        'items': {
          'type': 'string',
          'description': 'Larangan tegas diawali kata JANGAN.',
        },
      },
    },
    'required': [
      'category',
      'title',
      'triage',
      'summary',
      'live_caption',
      'steps',
      'do_not_list',
    ],
  };

  // Batas jumlah item diminta melalui instruksi untuk ringkasan pasca-live.
  static final Map<String, dynamic> _postLiveResponseSchema = () {
    final properties = Map<String, dynamic>.from(
      _firstAidResponseSchema['properties'] as Map,
    );
    for (final key in ['steps', 'do_not_list']) {
      final arraySchema = Map<String, dynamic>.from(properties[key] as Map);
      arraySchema.remove('minItems');
      arraySchema.remove('maxItems');
      properties[key] = arraySchema;
    }
    return {..._firstAidResponseSchema, 'properties': properties};
  }();

  static final Map<String, dynamic> _medicineResponseSchema = {
    'type': 'object',
    'properties': {
      'name': {
        'type': 'string',
        'description': 'Nama obat dan dosisnya, misal Paracetamol 500mg.',
      },
      'subtitle': {
        'type': 'string',
        'description': 'Bentuk obat dan info kemasan singkat, misal Tablet • Strip Kemasan.',
      },
      'drug_class': {
        'type': 'string',
        'enum': ['bebas', 'bebas_terbatas', 'keras', 'perlu_verifikasi'],
        'description': 'Golongan obat BPOM.',
      },
      'category_label': {
        'type': 'string',
        'description': 'Label golongan bahasa Indonesia, misal "Obat Bebas (Hijau)" atau "Obat Keras (Merah)".',
      },
      'indication': {
        'type': 'string',
        'description': 'Kegunaan utama obat dengan bahasa awam.',
      },
      'dosage': {
        'type': 'string',
        'description': 'Aturan pakai umum atau kewajiban resep dokter.',
      },
      'warning': {
        'type': 'string',
        'description': 'Peringatan penting sebelum minum obat ini.',
      },
      'side_effects': {
        'type': 'string',
        'description': 'Efek samping umum yang mungkin muncul.',
      },
      'confidence': {
        'type': 'string',
        'description': 'Tingkat keyakinan pembacaan, misal "AI 96%" atau "Perlu Cek Ulang".',
      },
    },
    'required': [
      'name',
      'subtitle',
      'drug_class',
      'category_label',
      'indication',
      'dosage',
      'warning',
      'side_effects',
      'confidence',
    ],
  };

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

    final inputItems = <Map<String, dynamic>>[];
    final promptBuffer = StringBuffer()
      ..writeln(
        'Nilai kondisi pertolongan pertama berdasarkan informasi berikut dan kembalikan JSON terstruktur:',
      );
    if (trimmedText.isNotEmpty) {
      promptBuffer.writeln('Keluhan pengguna: "$trimmedText"');
    } else {
      promptBuffer.writeln(
        'Pengguna hanya mengirim foto luka/gejala. Amati foto dengan hati-hati.',
      );
    }

    inputItems.add({'type': 'text', 'text': promptBuffer.toString()});

    if (imageBytes != null && imageBytes.isNotEmpty) {
      inputItems.add({
        'type': 'image',
        'data': base64Encode(imageBytes),
        'mime_type': mimeType,
      });
    }

    final jsonResult = await _createStructuredInteraction(
      model: GeminiConfigService.fastModel,
      fallbackModel: GeminiConfigService.accurateModel,
      thinkingLevel: 'minimal',
      systemInstruction: _firstAidSystemInstruction,
      input: inputItems,
      schema: _firstAidResponseSchema,
    );

    return FirstAidScenario.fromGeminiJson(
      jsonResult,
      capturedImagePath: capturedImagePath,
    );
  }

  /// Mengenali kemasan obat (OCR) atau mencari info obat.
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

    final inputItems = <Map<String, dynamic>>[];
    final promptBuffer = StringBuffer()
      ..writeln(
        'Identifikasi informasi obat berikut untuk pengguna di Indonesia dan kembalikan JSON sesuai skema.',
      );
    if (imageBytes != null && imageBytes.isNotEmpty) {
      promptBuffer.writeln(
        'Baca teks nama obat, dosis (mg/ml), bentuk sediaan, dan logo golongan pada foto kemasan/strip obat ini dengan teliti.',
      );
    }
    if (trimmedQuery.isNotEmpty) {
      promptBuffer.writeln('Nama obat / kata kunci pengguna: "$trimmedQuery"');
    }

    inputItems.add({'type': 'text', 'text': promptBuffer.toString()});

    if (imageBytes != null && imageBytes.isNotEmpty) {
      inputItems.add({
        'type': 'image',
        'data': base64Encode(imageBytes),
        'mime_type': mimeType,
      });
    }

    final jsonResult = await _createStructuredInteraction(
      model: GeminiConfigService.fastModel,
      fallbackModel: GeminiConfigService.accurateModel,
      thinkingLevel: 'low',
      systemInstruction: _medicineSystemInstruction,
      input: inputItems,
      schema: _medicineResponseSchema,
    );

    return MedicineInfo.fromGeminiJson(jsonResult);
  }

  /// Merangkum konteks dan percakapan sesi Live melalui API teks.
  Future<FirstAidScenario> summarizeLiveCall({
    required List<String> transcriptTurns,
    Uint8List? latestFrameBytes,
    String? capturedImagePath,
  }) async {
    final cleanedTurns = transcriptTurns
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (cleanedTurns.isEmpty &&
        (latestFrameBytes == null || latestFrameBytes.isEmpty)) {
      throw const GeminiApiException(
        'Belum ada percakapan atau gambar yang terekam pada sesi panggilan untuk dirangkum.',
      );
    }

    final transcriptText = cleanedTurns.isEmpty
        ? '(Tidak ada teks percakapan yang terekam; evaluasi dari gambar kamera terakhir yang dikirim selama panggilan.)'
        : cleanedTurns.join('\n');

    final inputItems = <Map<String, dynamic>>[
      {
        'type': 'text',
        'text':
            '''
Berikut adalah catatan transkrip lengkap dari sesi Panggilan Darurat Live antara penolong dan Aku Bantu AI:

--- TRANSKRIP SESI LIVE ---
$transcriptText
--- AKHIR TRANSKRIP ---

Instruksi:
1. Rangkum kondisi utama, gejala, dan tingkat triase SESUAI dengan masalah yang benar-benar dibahas pada transkrip di atas (dan foto kamera terakhir jika terlampir).
2. Jangan menyimpang ke kondisi lain yang tidak ada dalam transkrip.
3. Susun 3–5 langkah pertolongan lanjutan dan 2–4 larangan yang relevan dengan kondisi tersebut menggunakan bahasa Indonesia yang santai dan jelas.
''',
      },
    ];

    if (latestFrameBytes != null && latestFrameBytes.isNotEmpty) {
      inputItems.add({
        'type': 'image',
        'data': base64Encode(latestFrameBytes),
        'mime_type': detectImageMimeType(latestFrameBytes),
      });
    }

    Future<Map<String, dynamic>> summarize(List<Map<String, dynamic>> items) {
      return _createStructuredInteraction(
        model: GeminiConfigService.fastModel,
        fallbackModel: GeminiConfigService.accurateModel,
        thinkingLevel: 'low',
        systemInstruction: _postLiveSummarySystemInstruction,
        input: items,
        schema: _postLiveResponseSchema,
      );
    }

    var usedTranscriptOnly = false;
    late final Map<String, dynamic> jsonResult;
    try {
      jsonResult = await summarize(inputItems);
    } on GeminiApiException catch (error) {
      final status = error.statusCode;
      final canOmitImage =
          status == 413 ||
          status == 415 ||
          status == 429 ||
          (status != null && status >= 500);
      if (inputItems.length < 2 || cleanedTurns.isEmpty || !canOmitImage) {
        rethrow;
      }
      jsonResult = await summarize([inputItems.first]);
      usedTranscriptOnly = true;
    }

    final scenario = FirstAidScenario.fromGeminiJson(
      jsonResult,
      capturedImagePath: capturedImagePath,
    );
    return usedTranscriptOnly
        ? scenario.copyWith(
            summary:
                '${scenario.summary}\n\n'
                'Ringkasan dibuat dari transkrip tanpa foto terakhir setelah '
                'permintaan dengan foto gagal. Periksa kembali kondisi yang terlihat pada kamera.',
          )
        : scenario;
  }

  /// Menguji konektivitas & validitas API key dengan model ringan (`gemini-3.5-flash-lite`).
  Future<void> verifyApiKey(String candidateKey) async {
    final key = candidateKey.trim();
    if (key.isEmpty) {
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

  Future<Map<String, dynamic>> _createStructuredInteraction({
    required String model,
    String? fallbackModel,
    required String thinkingLevel,
    required String systemInstruction,
    required List<Map<String, dynamic>> input,
    required Map<String, dynamic> schema,
  }) async {
    final key = _config.apiKey;
    if (key.isEmpty) {
      throw const GeminiApiException(
        'Gemini API Key belum diatur. Ketuk ikon AI / 24/7 SIAGA untuk mengaturnya.',
      );
    }

    Map<String, dynamic> buildRequestBody(String targetModel) {
      // Model Flash tidak mendukung tingkat thinking minimal.
      final effectiveThinking =
          (targetModel == GeminiConfigService.accurateModel &&
              thinkingLevel == 'minimal')
          ? 'low'
          : thinkingLevel;
      return {
        'model': targetModel,
        'system_instruction': systemInstruction,
        'input': input,
        'generation_config': {'thinking_level': effectiveThinking},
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
        apiKey: key,
        body: buildRequestBody(model),
      );
    } on GeminiApiException catch (e) {
      final message = e.message.toLowerCase();
      final modelUnsupported =
          e.statusCode == 400 &&
          ((message.contains('model') &&
                  (message.contains('not supported') ||
                      message.contains('not found'))) ||
              (message.contains('thinking') && message.contains('support')));
      final canRetryWithFallback =
          e.statusCode == 404 ||
          e.statusCode == 429 ||
          (e.statusCode != null && e.statusCode! >= 500) ||
          modelUnsupported ||
          (e.statusCode == null &&
              (message.contains('high demand') ||
                  message.contains('unavailable')));
      if (canRetryWithFallback &&
          fallbackModel != null &&
          fallbackModel != model) {
        payload = await _postInteraction(
          apiKey: key,
          body: buildRequestBody(fallbackModel),
        );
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
      throw GeminiApiException(
        'Gagal mem-parsing JSON dari Gemini: ${e.message}',
      );
    }
  }

  /// Mendeteksi MIME type gambar dari header bytes (JPEG/PNG/WebP) dengan aman.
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
      'x-goog-api-key': apiKey,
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
      final errorMessage =
          _extractErrorMessage(decoded) ??
          'Permintaan Gemini API gagal (HTTP ${response.statusCode}).';
      throw GeminiApiException(errorMessage, statusCode: response.statusCode);
    }

    if (decoded == null) {
      throw const GeminiApiException('Respons server Gemini bukan JSON valid.');
    }

    final status = decoded['status']?.toString();
    if (status == 'failed' || status == 'cancelled' || status == 'incomplete') {
      final errorMessage =
          _extractErrorMessage(decoded) ??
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

  /// Mengekstrak teks model dari struktur `steps` pada Gemini Interactions API.
  @visibleForTesting
  static String? extractOutputText(Map<String, dynamic> payload) {
    final steps = payload['steps'];
    if (steps is! List) return null;

    String? lastModelOutput;
    for (final step in steps) {
      if (step is! Map) continue;
      if (step['type'] != 'model_output') continue;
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

  /// Menghapus pembungkus ```json ... ``` apabila muncul.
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
