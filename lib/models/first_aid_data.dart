import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum TriageLevel {
  safe, // Hijau - Rawat Mandiri
  caution, // Kuning - Waspada / Perlu Pemantauan
  emergency, // Merah - Darurat Segera
}

extension TriageLevelStyle on TriageLevel {
  String get badgeTitle {
    switch (this) {
      case TriageLevel.safe:
        return 'AMAN — Rawat Mandiri';
      case TriageLevel.caution:
        return 'WASPADA — Perlu Pemantauan';
      case TriageLevel.emergency:
        return 'DARURAT — Hubungi 112 Segera';
    }
  }

  String get shortLabel {
    switch (this) {
      case TriageLevel.safe:
        return 'Hijau';
      case TriageLevel.caution:
        return 'Kuning';
      case TriageLevel.emergency:
        return 'Merah';
    }
  }

  Color get accentColor {
    switch (this) {
      case TriageLevel.safe:
        return AppColors.safeGreen;
      case TriageLevel.caution:
        return AppColors.cautionAmber;
      case TriageLevel.emergency:
        return AppColors.emergencyRed;
    }
  }

  Color get tintColor {
    switch (this) {
      case TriageLevel.safe:
        return AppColors.safeTintSoft;
      case TriageLevel.caution:
        return AppColors.cautionTint;
      case TriageLevel.emergency:
        return AppColors.emergencyTint;
    }
  }

  Color get borderColor {
    switch (this) {
      case TriageLevel.safe:
        return AppColors.safeBorder;
      case TriageLevel.caution:
        return AppColors.cautionBorder;
      case TriageLevel.emergency:
        return AppColors.emergencyBorder;
    }
  }

  IconData get icon {
    switch (this) {
      case TriageLevel.safe:
        return Icons.verified_user_rounded;
      case TriageLevel.caution:
        return Icons.warning_amber_rounded;
      case TriageLevel.emergency:
        return Icons.emergency_rounded;
    }
  }
}

class FirstAidStep {
  const FirstAidStep({
    required this.number,
    required this.title,
    required this.detail,
    required this.durationBadge,
  });

  final String number;
  final String title;
  final String detail;
  final String durationBadge;
}

class FirstAidScenario {
  const FirstAidScenario({
    required this.id,
    required this.category,
    required this.offlineTag,
    required this.title,
    required this.triage,
    required this.summary,
    required this.steps,
    required this.doNotList,
    required this.icon,
    required this.solidColor,
    required this.liveCaption,
    this.capturedImagePath,
  });

  final String id;
  final String category;
  final String offlineTag;
  final String title;
  final TriageLevel triage;
  final String summary;
  final List<FirstAidStep> steps;
  final List<String> doNotList;
  final IconData icon;
  final Color solidColor;
  final String liveCaption;
  final String? capturedImagePath;

  FirstAidScenario copyWith({
    String? title,
    String? summary,
    TriageLevel? triage,
    String? capturedImagePath,
  }) {
    return FirstAidScenario(
      id: id,
      category: category,
      offlineTag: offlineTag,
      title: title ?? this.title,
      triage: triage ?? this.triage,
      summary: summary ?? this.summary,
      steps: steps,
      doNotList: doNotList,
      icon: icon,
      solidColor: solidColor,
      liveCaption: liveCaption,
      capturedImagePath: capturedImagePath ?? this.capturedImagePath,
    );
  }

  String toClipboardSummary() {
    final buffer = StringBuffer()
      ..writeln('Ringkasan Darurat — aku bantu')
      ..writeln('Kondisi: $title')
      ..writeln('Status Triase: ${triage.badgeTitle}')
      ..writeln('Ringkasan: $summary')
      ..writeln('')
      ..writeln('Langkah Penanganan:');
    for (final step in steps) {
      buffer.writeln('${step.number}. ${step.title} (${step.detail})');
    }
    buffer
      ..writeln('')
      ..writeln('JANGAN LAKUKAN:');
    for (final item in doNotList) {
      buffer.writeln('• $item');
    }
    buffer
      ..writeln('')
      ..writeln('Nomor Darurat Nasional: 112 | Ambulans: 119 | Damkar: 113')
      ..writeln('Catatan: Bukan pengganti tenaga medis profesional.');
    return buffer.toString();
  }
}

class EmergencyContactItem {
  const EmergencyContactItem({
    required this.number,
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String number;
  final String label;
  final String description;
  final IconData icon;
  final Color color;
}

class MedicineInfo {
  const MedicineInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.categoryLabel,
    required this.categoryColor,
    required this.categoryTint,
    required this.indication,
    required this.dosage,
    required this.warning,
    required this.sideEffects,
    required this.confidence,
    required this.dotColor,
    required this.keywords,
  });

  final String id;
  final String name;
  final String subtitle;
  final String categoryLabel;
  final Color categoryColor;
  final Color categoryTint;
  final String indication;
  final String dosage;
  final String warning;
  final String sideEffects;
  final String confidence;
  final Color dotColor;
  final List<String> keywords;
}

class FirstAidRepository {
  FirstAidRepository._();

  static const FirstAidScenario defaultBurnScenario = FirstAidScenario(
    id: 'burn',
    category: 'Luka Bakar',
    offlineTag: 'Luka',
    title: 'Luka Bakar Derajat 2 Ringan',
    triage: TriageLevel.caution,
    summary:
        'Dicurigai luka bakar derajat 2 ringan (ada lepuhan kecil). Area tampak kemerahan dan perlu pemantauan berkala.',
    icon: Icons.local_fire_department_rounded,
    solidColor: AppColors.primaryBlue,
    liveCaption:
        'Tetap tenang. Aliri luka bakar dengan air mengalir suhu ruang selama 10–15 menit. Jangan gunakan odol.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Aliri dengan air mengalir selama 15 menit.',
        detail: 'Gunakan air bersih suhu ruang, bukan air es.',
        durationBadge: '15 Menit',
      ),
      FirstAidStep(
        number: '02',
        title: 'Tutup longgar dengan kassa steril, jangan ditekan.',
        detail: 'Lindungi kulit melepuh dari kotoran dan gesekan.',
        durationBadge: 'Segera',
      ),
      FirstAidStep(
        number: '03',
        title: 'Berikan minum air putih jika korban sadar penuh.',
        detail: 'Membantu menjaga hidrasi tubuh dan menurunkan panik.',
        durationBadge: 'Pantau',
      ),
    ],
    doNotList: [
      'JANGAN oleskan odol, mentega, atau kecap.',
      'JANGAN pecahkan lepuhan kulit.',
    ],
  );

  static const FirstAidScenario cutScenario = FirstAidScenario(
    id: 'cut',
    category: 'Luka Sayat',
    offlineTag: 'Luka',
    title: 'Luka Sayat & Perdarahan',
    triage: TriageLevel.safe,
    summary:
        'Luka terbuka dangkal dengan perdarahan terkendali. Dapat ditangani mandiri dengan pembersihan steril.',
    icon: Icons.healing_rounded,
    solidColor: AppColors.primaryBlue,
    liveCaption:
        'Tekan area luka secara perlahan dengan kassa bersih selama 5 menit hingga darah berhenti mengalir.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Cuci tangan & bersihkan luka dengan air mengalir.',
        detail: 'Pastikan kotoran di sekitar luka terangkat lembut.',
        durationBadge: '2 Menit',
      ),
      FirstAidStep(
        number: '02',
        title: 'Tekan lembut dengan kassa steril hingga darah berhenti.',
        detail: 'Posisikan bagian luka sedikit lebih tinggi dari jantung.',
        durationBadge: '5 Menit',
      ),
      FirstAidStep(
        number: '03',
        title: 'Oleskan antiseptik tipis lalu tutup dengan plester bersih.',
        detail: 'Ganti balutan minimal 1 kali sehari atau saat basah.',
        durationBadge: 'Rawat',
      ),
    ],
    doNotList: [
      'JANGAN taburkan bubuk kopi atau ramuan tidak steril.',
      'JANGAN cabut benda tajam jika tertancap dalam.',
    ],
  );

  static const FirstAidScenario chestPainScenario = FirstAidScenario(
    id: 'chest',
    category: 'Darurat Akut',
    offlineTag: 'Darurat',
    title: 'Nyeri Dada & Sesak Napas',
    triage: TriageLevel.emergency,
    summary:
        'Tanda bahaya gangguan jantung atau pernapasan serius. Segera aktifkan layanan darurat 112 sekarang juga.',
    icon: Icons.monitor_heart_rounded,
    solidColor: AppColors.emergencyRed,
    liveCaption:
        'Dampingi korban duduk setengah bersandar, longgarkan pakaian ketat, dan segera hubungi 112.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Segera hubungi layanan darurat 112.',
        detail: 'Sebutkan lokasi tepat dan gejala utama korban.',
        durationBadge: 'Sekarang',
      ),
      FirstAidStep(
        number: '02',
        title: 'Bantu korban duduk tenang & longgarkan pakaian.',
        detail: 'Jangan biarkan korban berjalan atau banyak bergerak.',
        durationBadge: 'Sambil Tunggu',
      ),
      FirstAidStep(
        number: '03',
        title: 'Pantau napas dan kesadaran setiap menit.',
        detail: 'Siap lakukan kompresi dada jika korban tidak merespons.',
        durationBadge: 'Kontinu',
      ),
    ],
    doNotList: [
      'JANGAN beri makan atau minum saat korban sesak berat.',
      'JANGAN biarkan korban mengemudi sendiri ke rumah sakit.',
    ],
  );

  static const FirstAidScenario chokingScenario = FirstAidScenario(
    id: 'choking',
    category: 'Tersedak',
    offlineTag: 'Pernapasan',
    title: 'Tersedak (Heimlich Maneuver)',
    triage: TriageLevel.emergency,
    summary:
        'Sumbatan jalan napas membutuhkan tindakan cepat dalam hitungan detik agar oksigen kembali mengalir.',
    icon: Icons.air_rounded,
    solidColor: AppColors.primaryBlueDark,
    liveCaption:
        'Jika korban tidak bisa batuk atau bersuara, lakukan 5 tepukan punggung diikuti 5 tekanan perut ke atas.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Berikan 5 tepukan tegas di antara tulang belikat.',
        detail: 'Condongkan tubuh korban sedikit ke depan agar gravitasi membantu.',
        durationBadge: '5x Tepuk',
      ),
      FirstAidStep(
        number: '02',
        title: 'Lakukan 5 tekanan perut (Heimlich) ke dalam & atas.',
        detail: 'Letakkan kepalan tepat di atas pusar, tarik cepat ke arah dalam.',
        durationBadge: '5x Tekan',
      ),
      FirstAidStep(
        number: '03',
        title: 'Ulangi bergantian & hubungi 112 jika belum berhasil.',
        detail: 'Jika korban pingsan, segera mulai RJP/CPR sambil menunggu bantuan.',
        durationBadge: 'Darurat',
      ),
    ],
    doNotList: [
      'JANGAN masukkan jari ke mulut secara membabi buta.',
      'JANGAN beri air minum saat korban masih tersedak.',
    ],
  );

  static const FirstAidScenario faintingScenario = FirstAidScenario(
    id: 'fainting',
    category: 'Pingsan',
    offlineTag: 'Pernapasan',
    title: 'Pingsan & Posisi Pemulihan',
    triage: TriageLevel.caution,
    summary:
        'Korban kehilangan kesadaran sementara namun masih bernapas normal. Pastikan aliran napas tetap terbuka.',
    icon: Icons.accessibility_new_rounded,
    solidColor: AppColors.primaryBlue,
    liveCaption:
        'Baringkan korban di tempat aman dan datar, angkat kedua kaki sedikit ke atas, lalu cek respons napasnya.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Cek respons & pastikan korban masih bernapas normal.',
        detail: 'Panggil nama korban dan periksa naik-turunnya dada selama 10 detik.',
        durationBadge: '10 Detik',
      ),
      FirstAidStep(
        number: '02',
        title: 'Baringkan telentang & tinggikan kaki ±30 cm.',
        detail: 'Longgarkan kerah baju, ikat pinggang, atau dasi yang ketat.',
        durationBadge: 'Posisi',
      ),
      FirstAidStep(
        number: '03',
        title: 'Miringkan ke posisi pemulihan jika muntah atau mengantuk.',
        detail: 'Hubungi 112 bila tidak sadar kembali dalam 1 menit.',
        durationBadge: '1 Menit',
      ),
    ],
    doNotList: [
      'JANGAN menyiram wajah atau menampar pipi korban.',
      'JANGAN beri minum sebelum korban benar-benar sadar penuh.',
    ],
  );

  static const FirstAidScenario cprScenario = FirstAidScenario(
    id: 'cpr',
    category: 'RJP / CPR',
    offlineTag: 'Darurat',
    title: 'Resusitasi Jantung Paru (CPR)',
    triage: TriageLevel.emergency,
    summary:
        'Untuk korban tidak sadar dan tidak bernapas normal. Kompresi dada segera meningkatkan peluang selamat.',
    icon: Icons.favorite_rounded,
    solidColor: AppColors.emergencyRed,
    liveCaption:
        'Tekan kuat dan cepat di tengah dada dengan ritme 100–120 kali per menit sambil menunggu tim 112.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Pastikan area aman & segera panggil 112 (speaker).',
        detail: 'Minta orang sekitar mengambil AED jika tersedia di lokasi.',
        durationBadge: 'Cepat',
      ),
      FirstAidStep(
        number: '02',
        title: 'Kompresi di tengah dada, kedalaman 5–6 cm.',
        detail: 'Jaga ritme 100–120 kali/menit & biarkan dada mengembang penuh.',
        durationBadge: '100-120/mnt',
      ),
      FirstAidStep(
        number: '03',
        title: 'Teruskan kompresi tanpa jeda sampai bantuan tiba.',
        detail: 'Ganti penolong tiap 2 menit jika lelah agar tekanan tetap efektif.',
        durationBadge: 'Kontinu',
      ),
    ],
    doNotList: [
      'JANGAN ragu menekan cukup dalam karena takut menyakiti.',
      'JANGAN menghentikan kompresi lebih dari 10 detik.',
    ],
  );

  static const List<FirstAidScenario> scenarios = [
    defaultBurnScenario,
    cutScenario,
    chestPainScenario,
  ];

  static const List<FirstAidScenario> offlineGuides = [
    defaultBurnScenario,
    chokingScenario,
    faintingScenario,
    cutScenario,
    cprScenario,
    chestPainScenario,
  ];

  static const List<String> offlineCategories = [
    'Semua',
    'Luka',
    'Pernapasan',
    'Darurat',
  ];

  static const List<String> conditionOptions = [
    'Luka Bakar',
    'Luka Sayat / Pendarahan',
    'Tersedak',
    'Pingsan / Lemas',
    'Nyeri Dada / Sesak Napas',
    'RJP / Tidak Sadar',
    'Lainnya',
  ];

  static const List<String> consciousnessOptions = [
    'Sadar Penuh',
    'Pusing / Lemas',
    'Tidak Sadar',
  ];

  /// Analisis teks keluhan/luka pengguna menjadi skenario pertolongan pertama
  static FirstAidScenario analyzeConditionText(
    String rawText, {
    String? capturedImagePath,
  }) {
    final text = rawText.trim().toLowerCase();

    if (text.contains('bakar') ||
        text.contains('panas') ||
        text.contains('lepuh') ||
        text.contains('setrika') ||
        text.contains('knalpot') ||
        text.contains('api') ||
        text.contains('minyak')) {
      return defaultBurnScenario.copyWith(
        summary: rawText.trim().isEmpty
            ? defaultBurnScenario.summary
            : 'Berdasarkan laporan "$rawText": ${defaultBurnScenario.summary}',
        capturedImagePath: capturedImagePath,
      );
    }

    if (text.contains('sedak') ||
        text.contains('tulang') ||
        text.contains('kerongkongan') ||
        text.contains('tersumbat')) {
      return chokingScenario.copyWith(
        summary: 'Berdasarkan laporan "$rawText": ${chokingScenario.summary}',
        capturedImagePath: capturedImagePath,
      );
    }

    if (text.contains('cpr') ||
        text.contains('rjp') ||
        text.contains('henti jantung') ||
        text.contains('tidak bernapas') ||
        text.contains('tidak ada napas')) {
      return cprScenario.copyWith(
        summary: 'Berdasarkan laporan "$rawText": ${cprScenario.summary}',
        capturedImagePath: capturedImagePath,
      );
    }

    if (text.contains('dada') ||
        text.contains('sesak') ||
        text.contains('napas') ||
        text.contains('jantung') ||
        text.contains('asma')) {
      return chestPainScenario.copyWith(
        summary: 'Berdasarkan laporan "$rawText": ${chestPainScenario.summary}',
        capturedImagePath: capturedImagePath,
      );
    }

    if (text.contains('pingsan') ||
        text.contains('tidak sadar') ||
        text.contains('lemas') ||
        text.contains('pusing') ||
        text.contains('ambruk')) {
      return faintingScenario.copyWith(
        summary: 'Berdasarkan laporan "$rawText": ${faintingScenario.summary}',
        capturedImagePath: capturedImagePath,
      );
    }

    if (text.contains('sayat') ||
        text.contains('iris') ||
        text.contains('darah') ||
        text.contains('pisau') ||
        text.contains('kaca') ||
        text.contains('robek') ||
        text.contains('luka')) {
      return cutScenario.copyWith(
        summary: 'Berdasarkan laporan "$rawText": ${cutScenario.summary}',
        capturedImagePath: capturedImagePath,
      );
    }

    return FirstAidScenario(
      id: 'custom',
      category: 'Analisis Teks',
      offlineTag: 'Darurat',
      title: 'Kondisi Perlu Pemantauan',
      triage: TriageLevel.caution,
      summary: rawText.trim().isEmpty
          ? 'Lakukan evaluasi awal kesadaran, pernapasan, dan perdarahan. Hubungi 112 bila gejala memburuk.'
          : 'Laporan Anda: "$rawText". Pantau tanda vital korban dan segera hubungi tenaga medis jika gejala memberat.',
      icon: Icons.medical_services_rounded,
      solidColor: AppColors.primaryBlue,
      liveCaption:
          'Tetap tenang. Pastikan lingkungan aman, periksa kesadaran dan napas korban secara berkala.',
      capturedImagePath: capturedImagePath,
      steps: const [
        FirstAidStep(
          number: '01',
          title: 'Pastikan lokasi aman untuk penolong dan korban.',
          detail: 'Hindari bahaya tambahan seperti listrik, api, atau lalu lintas.',
          durationBadge: 'Awal',
        ),
        FirstAidStep(
          number: '02',
          title: 'Periksa kesadaran, jalan napas, dan adanya perdarahan.',
          detail: 'Catat kapan gejala dimulai agar mudah disampaikan ke dokter.',
          durationBadge: '1 Menit',
        ),
        FirstAidStep(
          number: '03',
          title: 'Hubungi 112 atau kunjungi fasilitas kesehatan terdekat.',
          detail: 'Terutama jika nyeri berat, sesak, demam tinggi, atau tidak sadar.',
          durationBadge: 'Pantau',
        ),
      ],
      doNotList: const [
        'JANGAN memberikan obat tanpa mengetahui riwayat alergi korban.',
        'JANGAN memindahkan korban bila dicurigai cedera tulang belakang/leher.',
      ],
    );
  }

  static const List<EmergencyContactItem> emergencyContacts = [
    EmergencyContactItem(
      number: '112',
      label: 'Darurat',
      description: 'Layanan Darurat Nasional bebas pulsa 24 jam.',
      icon: Icons.phone_in_talk_rounded,
      color: AppColors.emergencyRed,
    ),
    EmergencyContactItem(
      number: '119',
      label: 'Ambulans',
      description: 'Bantuan medis darurat & PSC 119 Kemenkes.',
      icon: Icons.local_hospital_rounded,
      color: AppColors.primaryBlue,
    ),
    EmergencyContactItem(
      number: '113',
      label: 'Damkar',
      description: 'Pemadam kebakaran, evakuasi & penyelamatan.',
      icon: Icons.local_fire_department_rounded,
      color: AppColors.primaryBlueDark,
    ),
  ];

  static const List<String> liveCallCaptions = [
    'Tetap tenang. Aliri luka bakar dengan air mengalir suhu ruang selama 10–15 menit. Jangan gunakan odol.',
    'Bagus, arahkan kamera lebih dekat ke area luka agar tingkat keparahan dapat dipantau lebih jelas.',
    'Apakah korban merasa pusing, sesak napas, atau lepuhan meluas lebih besar dari telapak tangan?',
  ];

  static const List<MedicineInfo> medicines = [
    MedicineInfo(
      id: 'paracetamol',
      name: 'Paracetamol 500mg',
      subtitle: 'Kaplet • Strip Kemasan Biru-Putih',
      categoryLabel: 'Obat Bebas (Hijau)',
      categoryColor: AppColors.safeGreen,
      categoryTint: AppColors.safeTint,
      indication:
          'Pereda demam, nyeri ringan hingga sedang (sakit kepala, nyeri otot, atau sakit gigi).',
      dosage:
          'Dewasa: 1 tablet (3–4 kali sehari jika diperlukan).\nMaksimal 4 tablet per 24 jam tanpa anjuran dokter.',
      warning:
          'Peringatan: Hindari jika ada gangguan hati berat atau alergi paracetamol.',
      sideEffects:
          'Jarang terjadi; dapat berupa mual ringan atau ruam kulit pada individu sensitif.',
      confidence: 'Cocok 98%',
      dotColor: AppColors.safeGreen,
      keywords: ['paracetamol', 'panadol', 'sanmol', 'biogesic', 'demam', 'pusing'],
    ),
    MedicineInfo(
      id: 'ibuprofen',
      name: 'Ibuprofen 400mg',
      subtitle: 'Tablet Salut Selaput • Strip Kemasan',
      categoryLabel: 'Obat Bebas Terbatas (Biru)',
      categoryColor: AppColors.primaryBlue,
      categoryTint: AppColors.featureBlueTint,
      indication:
          'Meredakan nyeri disertai peradangan, nyeri haid, keseleo ringan, dan demam.',
      dosage:
          'Dewasa: 1 tablet setelah makan (maks. 3 kali sehari sesuai kebutuhan).',
      warning:
          'Peringatan: Hati-hati pada penderita maag, tukak lambung, atau gangguan ginjal.',
      sideEffects:
          'Dapat memicu rasa perih di lambung, pusing ringan, atau mual.',
      confidence: 'Cocok 95%',
      dotColor: AppColors.primaryBlue,
      keywords: ['ibuprofen', 'proris', 'radang', 'nyeri haid', 'bengkak'],
    ),
    MedicineInfo(
      id: 'amoxicillin',
      name: 'Amoxicillin 500mg',
      subtitle: 'Kapsul • Wajib Resep Dokter',
      categoryLabel: 'Obat Keras (Merah)',
      categoryColor: AppColors.emergencyRed,
      categoryTint: AppColors.emergencyTint,
      indication:
          'Antibiotik untuk infeksi bakteri tertentu sesuai diagnosis dan resep dokter.',
      dosage: 'Dosis wajib mengikuti resep dokter & harus dihabiskan sesuai jadwal.',
      warning:
          'Peringatan: Jangan dikonsumsi tanpa resep. Hentikan jika muncul gatal/bengkak (alergi penisilin).',
      sideEffects:
          'Diare ringan, mual, atau reaksi alergi pada sebagian pasien.',
      confidence: 'Cocok 94%',
      dotColor: AppColors.emergencyRed,
      keywords: ['amoxicillin', 'amoksisilin', 'antibiotik', 'infeksi'],
    ),
    MedicineInfo(
      id: 'antasida',
      name: 'Antasida DOEN',
      subtitle: 'Tablet Kunyah • Strip Kemasan',
      categoryLabel: 'Obat Bebas (Hijau)',
      categoryColor: AppColors.safeGreen,
      categoryTint: AppColors.safeTint,
      indication:
          'Menetralkan asam lambung untuk meredakan nyeri ulu hati, mual, kembung, dan gejala maag.',
      dosage:
          'Dewasa: 1–2 tablet dikunyah, 3–4 kali sehari (1 jam sebelum atau 2 jam setelah makan).',
      warning:
          'Peringatan: Beri jeda minimal 2 jam dari obat lain & hati-hati pada gangguan ginjal.',
      sideEffects:
          'Dapat menyebabkan sembelit atau diare ringan.',
      confidence: 'Cocok 96%',
      dotColor: AppColors.safeGreen,
      keywords: ['antasida', 'promag', 'mylanta', 'maag', 'lambung', 'kembung'],
    ),
    MedicineInfo(
      id: 'cetirizine',
      name: 'Cetirizine 10mg',
      subtitle: 'Tablet Salut Selaput • Strip Kemasan',
      categoryLabel: 'Obat Bebas Terbatas (Biru)',
      categoryColor: AppColors.primaryBlue,
      categoryTint: AppColors.featureBlueTint,
      indication:
          'Antihistamin untuk meredakan gejala alergi seperti gatal, bentol, bersin, atau mata berair.',
      dosage: 'Dewasa: 1 tablet sekali sehari (umumnya diminum malam hari).',
      warning:
          'Peringatan: Dapat menyebabkan kantuk pada sebagian orang; hindari mengemudi.',
      sideEffects: 'Mengantuk ringan, mulut kering, atau rasa lelah.',
      confidence: 'Cocok 93%',
      dotColor: AppColors.primaryBlue,
      keywords: ['cetirizine', 'incidal', 'alergi', 'gatal', 'bentol', 'bersin'],
    ),
  ];

  /// Mencari & menganalisis informasi obat berdasarkan input teks nama obat / keluhan
  static MedicineInfo searchMedicineByText(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return medicines.first;

    for (final med in medicines) {
      if (med.name.toLowerCase().contains(q) ||
          med.keywords.any((kw) => q.contains(kw) || kw.contains(q))) {
        return med;
      }
    }

    return MedicineInfo(
      id: 'custom-$q',
      name: rawQuery.trim(),
      subtitle: 'Hasil Pencarian Teks Manual',
      categoryLabel: 'Perlu Verifikasi Apoteker',
      categoryColor: AppColors.primaryBlueDark,
      categoryTint: AppColors.featureBlueTint,
      indication:
          'Informasi terverifikasi untuk "${rawQuery.trim()}" belum tersedia pada basis data offline.',
      dosage:
          'Jangan mengonsumsi obat sebelum memeriksa label resmi kemasan dan berkonsultasi dengan apoteker/dokter.',
      warning:
          'Peringatan: Pastikan tanggal kedaluwarsa, dosis sesuai usia/berat badan, dan riwayat alergi obat.',
      sideEffects:
          'Cek brosur dalam kemasan untuk daftar efek samping serta interaksi obat.',
      confidence: 'Manual',
      dotColor: AppColors.primaryBlueDark,
      keywords: const [],
    );
  }
}
