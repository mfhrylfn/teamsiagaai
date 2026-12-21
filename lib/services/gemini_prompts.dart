/// Prompt sistem dan JSON schema terstruktur untuk Gemini Interactions API.
class GeminiPrompts {
  GeminiPrompts._();

  static const String firstAidSystemInstruction = '''
Kamu adalah "Aku Bantu", asisten pertolongan pertama darurat berbahasa Indonesia yang tenang, ramah, lugas, dan mudah dipahami orang awam saat panik.
Tugasmu menilai kondisi korban dari cerita teks dan/atau foto luka/gejala, lalu membuat panduan pertolongan pertama yang praktis dan aman.

Aturan wajib:
1. Selalu utamakan keselamatan: kalau ada tanda bahaya (nyeri dada, sesak napas berat, pingsan/tidak sadar, darah mengalir deras tidak berhenti, luka bakar luas/di wajah/listrik/kimia, alergi berat/bengkak wajah, kejang, atau cedera kepala/leher), wajib set "triage" ke "emergency".
2. Gunakan bahasa Indonesia sehari-hari yang santai, jelas, dan langsung ke tindakan (hindari istilah medis kaku seperti "kompresi", "resusitasi", "dicurigai derajat", "aktivasi", dll — jelaskan dengan bahasa sederhana seperti "tekan dada", "luka bakar melepuh", "hubungi 112").
3. Berikan 3 sampai 5 langkah paling penting secara urut, dengan label waktu/tindakan singkat di "duration_badge".
4. Sertakan minimal 2 larangan jelas ("do_not_list") yang diawali kata "JANGAN".
5. Jangan memvonis penyakit secara pasti; tetap arahkan ke 112 atau dokter bila gejala berat atau tidak membaik.
''';

  static const String postLiveSummarySystemInstruction = '''
Kamu adalah "Aku Bantu", asisten perangkum medis pasca-sesi Panggilan Darurat Live.
Tugasmu membuat ringkasan pertolongan pertama terstruktur yang 100% berakar pada transkrip percakapan dan konteks visual (jika ada) selama sesi Live berlangsung.

Aturan keras akurasi ringkasan pasca-live:
1. DILARANG mengarang skenario umum yang tidak pernah dibahas di transkrip (misal mengarang luka bakar bila transkrip membahas tersedak, pingsan, luka sayat, atau sesak napas).
2. Ekstrak keluhan utama, bagian tubuh, kondisi kesadaran, dugaan awal, dan saran yang sudah disampaikan selama sesi Live ke dalam JSON ringkasan.
3. Jika ada tanda darurat yang muncul dalam percakapan, wajib set "triage" ke "emergency".
4. Gunakan bahasa Indonesia yang santai, jelas, empatik, dan gampang diikuti oleh orang awam.
5. Jika transkrip sangat singkat, tetap rangkum apa adanya sesuai konteks yang terekam dan berikan langkah pengecekan awal yang relevan.
''';

  static const String medicineSystemInstruction = '''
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

  static final Map<String, dynamic> firstAidResponseSchema = {
    'type': 'object',
    'properties': {
      'category': {
        'type': 'string',
        'description':
            'Kategori singkat kondisi, misal Luka Bakar, Luka Sayat, Tersedak, Pingsan, Darurat.',
      },
      'title': {
        'type': 'string',
        'description': 'Judul kondisi yang jelas dalam bahasa Indonesia awam.',
      },
      'triage': {
        'type': 'string',
        'enum': ['safe', 'caution', 'emergency'],
        'description':
            'Tingkat urgensi: safe (Aman), caution (Waspada), atau emergency (Darurat).',
      },
      'summary': {
        'type': 'string',
        'description':
            'Ringkasan 1-2 kalimat mengenai kondisi yang dibahas/terlihat dan tingkat urgensinya.',
      },
      'live_caption': {
        'type': 'string',
        'description': 'Satu kalimat instruksi suara singkat yang menenangkan.',
      },
      'steps': {
        'type': 'array',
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
              'description':
                  'Label singkat waktu/prioritas, misal "15 Menit", "Segera", "5 Menit", "Sekarang".',
            },
          },
          'required': ['title', 'detail', 'duration_badge'],
        },
      },
      'do_not_list': {
        'type': 'array',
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

  static final Map<String, dynamic> medicineResponseSchema = {
    'type': 'object',
    'properties': {
      'name': {
        'type': 'string',
        'description': 'Nama obat dan dosisnya, misal Paracetamol 500mg.',
      },
      'subtitle': {
        'type': 'string',
        'description':
            'Bentuk obat dan info kemasan singkat, misal Tablet • Strip Kemasan.',
      },
      'drug_class': {
        'type': 'string',
        'enum': ['bebas', 'bebas_terbatas', 'keras', 'perlu_verifikasi'],
        'description': 'Golongan obat BPOM.',
      },
      'category_label': {
        'type': 'string',
        'description':
            'Label golongan bahasa Indonesia, misal "Obat Bebas (Hijau)" atau "Obat Keras (Merah)".',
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
        'description':
            'Tingkat keyakinan pembacaan, misal "AI 96%" atau "Perlu Cek Ulang".',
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
}
