import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum TriageLevel {
  safe, // Hijau - Aman dirawat di rumah
  caution, // Kuning - Waspada / perlu dipantau
  emergency, // Merah - Darurat segera
}

extension TriageLevelStyle on TriageLevel {
  String get badgeTitle {
    switch (this) {
      case TriageLevel.safe:
        return 'AMAN — Bisa Dirawat di Rumah';
      case TriageLevel.caution:
        return 'WASPADA — Perlu Dipantau';
      case TriageLevel.emergency:
        return 'DARURAT — Hubungi 112 Sekarang';
    }
  }

  String get shortLabel {
    switch (this) {
      case TriageLevel.safe:
        return 'Aman';
      case TriageLevel.caution:
        return 'Waspada';
      case TriageLevel.emergency:
        return 'Darurat';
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
    this.isAiGenerated = false,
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
  final bool isAiGenerated;

  FirstAidScenario copyWith({
    String? id,
    String? category,
    String? offlineTag,
    String? title,
    TriageLevel? triage,
    String? summary,
    List<FirstAidStep>? steps,
    List<String>? doNotList,
    IconData? icon,
    Color? solidColor,
    String? liveCaption,
    String? capturedImagePath,
    bool? isAiGenerated,
  }) {
    return FirstAidScenario(
      id: id ?? this.id,
      category: category ?? this.category,
      offlineTag: offlineTag ?? this.offlineTag,
      title: title ?? this.title,
      triage: triage ?? this.triage,
      summary: summary ?? this.summary,
      steps: steps ?? this.steps,
      doNotList: doNotList ?? this.doNotList,
      icon: icon ?? this.icon,
      solidColor: solidColor ?? this.solidColor,
      liveCaption: liveCaption ?? this.liveCaption,
      capturedImagePath: capturedImagePath ?? this.capturedImagePath,
      isAiGenerated: isAiGenerated ?? this.isAiGenerated,
    );
  }

  factory FirstAidScenario.fromGeminiJson(
    Map<String, dynamic> json, {
    String? capturedImagePath,
  }) {
    final triageStr = (json['triage']?.toString() ?? 'caution').toLowerCase();
    final triage = switch (triageStr) {
      'safe' || 'hijau' || 'aman' => TriageLevel.safe,
      'emergency' || 'merah' || 'darurat' => TriageLevel.emergency,
      _ => TriageLevel.caution,
    };

    final category = (json['category']?.toString().trim().isNotEmpty ?? false)
        ? json['category'].toString().trim()
        : 'Analisis AI';

    final rawSteps = json['steps'];
    final parsedSteps = <FirstAidStep>[];
    if (rawSteps is List) {
      for (final item in rawSteps) {
        if (item is! Map) continue;
        final title = item['title']?.toString().trim() ?? '';
        final detail = item['detail']?.toString().trim() ?? '';
        final badge = item['duration_badge']?.toString().trim() ?? 'Segera';
        if (title.isEmpty) continue;
        parsedSteps.add(
          FirstAidStep(
            number: (parsedSteps.length + 1).toString().padLeft(2, '0'),
            title: title,
            detail: detail.isEmpty
                ? 'Lakukan pelan-pelan dan tetap tenang.'
                : detail,
            durationBadge: badge.isEmpty ? 'Segera' : badge,
          ),
        );
      }
    }

    if (parsedSteps.isEmpty) {
      parsedSteps.add(
        const FirstAidStep(
          number: '01',
          title: 'Pastikan kondisi korban aman dan cek responsnya.',
          detail: 'Panggil namanya dan perhatikan apakah masih bernapas normal.',
          durationBadge: 'Segera',
        ),
      );
    }

    final rawDoNot = json['do_not_list'];
    final parsedDoNot = <String>[];
    if (rawDoNot is List) {
      for (final item in rawDoNot) {
        final text = item?.toString().trim() ?? '';
        if (text.isNotEmpty) parsedDoNot.add(text);
      }
    }
    if (parsedDoNot.isEmpty) {
      parsedDoNot.add(
        'JANGAN menunda hubungi 112 atau ke IGD jika kondisi korban memburuk.',
      );
    }

    final lowerCat = category.toLowerCase();
    final icon = switch (triage) {
      TriageLevel.emergency =>
        lowerCat.contains('sedak') || lowerCat.contains('napas')
            ? Icons.air_rounded
            : lowerCat.contains('jantung') || lowerCat.contains('cpr')
                ? Icons.favorite_rounded
                : Icons.emergency_rounded,
      TriageLevel.caution => lowerCat.contains('bakar')
          ? Icons.local_fire_department_rounded
          : lowerCat.contains('pingsan')
              ? Icons.accessibility_new_rounded
              : Icons.medical_services_rounded,
      TriageLevel.safe => Icons.healing_rounded,
    };

    return FirstAidScenario(
      id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      offlineTag: triage == TriageLevel.emergency ? 'Darurat' : 'AI',
      title: (json['title']?.toString().trim().isNotEmpty ?? false)
          ? json['title'].toString().trim()
          : 'Ringkasan Kondisi Korban',
      triage: triage,
      summary: (json['summary']?.toString().trim().isNotEmpty ?? false)
          ? json['summary'].toString().trim()
          : 'Pantau kondisi korban secara rutin dan hubungi bantuan medis bila memburuk.',
      steps: parsedSteps,
      doNotList: parsedDoNot,
      icon: icon,
      solidColor: triage == TriageLevel.emergency
          ? AppColors.emergencyRed
          : AppColors.primaryBlue,
      liveCaption: (json['live_caption']?.toString().trim().isNotEmpty ?? false)
          ? json['live_caption'].toString().trim()
          : 'Tetap tenang, ikuti langkah pertolongan satu per satu.',
      capturedImagePath: capturedImagePath,
      isAiGenerated: true,
    );
  }

  String toClipboardSummary() {
    final buffer = StringBuffer()
      ..writeln('Ringkasan Darurat — Aku Bantu')
      ..writeln('Kondisi: $title')
      ..writeln('Status: ${triage.badgeTitle}')
      ..writeln('Ringkasan: $summary')
      ..writeln('')
      ..writeln('Langkah Pertolongan:');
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
      ..writeln('Nomor Darurat: 112 | Ambulans: 119 | Damkar: 113')
      ..writeln('Aku bantu, tapi aku bukan pengganti tenaga medis profesional.');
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

  factory MedicineInfo.fromGeminiJson(Map<String, dynamic> json) {
    final drugClass = (json['drug_class']?.toString() ?? 'perlu_verifikasi')
        .toLowerCase();

    final (Color badgeColor, Color tint, String defaultLabel) =
        switch (drugClass) {
      'bebas' => (
          AppColors.safeGreen,
          AppColors.safeTint,
          'Obat Bebas (Hijau)',
        ),
      'bebas_terbatas' => (
          AppColors.primaryBlue,
          AppColors.featureBlueTint,
          'Obat Bebas Terbatas (Biru)',
        ),
      'keras' => (
          AppColors.emergencyRed,
          AppColors.emergencyTint,
          'Obat Keras (Merah)',
        ),
      _ => (
          AppColors.primaryBlueDark,
          AppColors.featureBlueTint,
          'Tanyakan ke Apoteker',
        ),
    };

    final rawName = json['name']?.toString().trim() ?? '';
    final name = rawName.isEmpty ? 'Obat Terbaca AI' : rawName;
    final rawLabel = json['category_label']?.toString().trim() ?? '';
    final rawSubtitle = json['subtitle']?.toString().trim() ?? '';
    final rawConfidence = json['confidence']?.toString().trim() ?? '';

    return MedicineInfo(
      id: 'ai-med-${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
      name: name,
      subtitle: rawSubtitle.isEmpty ? 'Hasil Baca Kemasan AI' : rawSubtitle,
      categoryLabel: rawLabel.isEmpty ? defaultLabel : rawLabel,
      categoryColor: badgeColor,
      categoryTint: tint,
      indication: (json['indication']?.toString().trim().isNotEmpty ?? false)
          ? json['indication'].toString().trim()
          : 'Tanyakan ke apoteker atau dokter untuk kegunaan tepatnya.',
      dosage: (json['dosage']?.toString().trim().isNotEmpty ?? false)
          ? json['dosage'].toString().trim()
          : 'Ikuti aturan pakai di kemasan atau sesuai resep dokter.',
      warning: (json['warning']?.toString().trim().isNotEmpty ?? false)
          ? json['warning'].toString().trim()
          : 'Perhatian: Cek tanggal kedaluwarsa dan riwayat alergi obat sebelum diminum.',
      sideEffects: (json['side_effects']?.toString().trim().isNotEmpty ?? false)
          ? json['side_effects'].toString().trim()
          : 'Baca aturan pakai pada kemasan untuk info efek samping.',
      confidence: rawConfidence.isEmpty ? 'Gemini AI' : rawConfidence,
      dotColor: badgeColor,
    );
  }
}

class FirstAidRepository {
  FirstAidRepository._();

  static const FirstAidScenario burnGuide = FirstAidScenario(
    id: 'burn',
    category: 'Luka Bakar',
    offlineTag: 'Luka',
    title: 'Luka Bakar Ringan & Melepuh',
    triage: TriageLevel.caution,
    summary:
        'Kulit tampak merah atau ada lepuhan kecil akibat benda panas. Dinginkan segera dengan air biasa dan pantau lukanya.',
    icon: Icons.local_fire_department_rounded,
    solidColor: AppColors.deepBlue,
    liveCaption:
        'Tenang ya. Aliri bagian yang terbakar dengan air keran biasa selama 15 menit. Jangan kasih odol atau es.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Siram pakai air keran biasa selama 15 menit.',
        detail:
            'Gunakan air mengalir suhu biasa (bukan air es) supaya panas di kulit cepat turun.',
        durationBadge: '15 Menit',
      ),
      FirstAidStep(
        number: '02',
        title: 'Lepas cincin, jam tangan, atau baju yang tidak menempel.',
        detail:
            'Lakukan sebelum area luka membengkak. Kalau kain menempel di luka, jangan ditarik paksa.',
        durationBadge: 'Segera',
      ),
      FirstAidStep(
        number: '03',
        title: 'Tutup longgar pakai kain bersih atau kassa steril.',
        detail:
            'Supaya luka tetap bersih dan tidak kena kotoran. Kasih minum air putih kalau korban sadar.',
        durationBadge: 'Pantau',
      ),
    ],
    doNotList: [
      'JANGAN oleskan odol, mentega, minyak, atau kecap ke luka.',
      'JANGAN pecahkan gelembung kulit yang melepuh.',
    ],
  );

  static const FirstAidScenario cutGuide = FirstAidScenario(
    id: 'cut',
    category: 'Luka Sayat',
    offlineTag: 'Luka',
    title: 'Luka Terbuka & Berdarah',
    triage: TriageLevel.safe,
    summary:
        'Luka iris atau gores yang darahnya masih bisa dihentikan dengan ditekan pelan dan dibersihkan.',
    icon: Icons.healing_rounded,
    solidColor: AppColors.cyanBlue,
    liveCaption:
        'Tekan bagian luka pakai kain atau kassa bersih selama 5 menit sampai darahnya berhenti.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Cuci tangan dan bilas luka pakai air bersih mengalir.',
        detail: 'Bersihkan pelan-pelan supaya debu atau kotoran hilang.',
        durationBadge: '2 Menit',
      ),
      FirstAidStep(
        number: '02',
        title: 'Tekan luka pakai kain bersih atau kassa sampai darah berhenti.',
        detail:
            'Kalau bisa, posisikan bagian yang luka lebih tinggi dari dada agar darah cepat reda.',
        durationBadge: '5 Menit',
      ),
      FirstAidStep(
        number: '03',
        title: 'Oles obat merah/antiseptik tipis lalu tutup plester.',
        detail:
            'Ganti plester tiap hari atau langsung ganti kalau basah/kotor.',
        durationBadge: 'Rawat',
      ),
    ],
    doNotList: [
      'JANGAN taburkan bubuk kopi, tanah, atau ramuan apa pun ke luka.',
      'JANGAN cabut benda tajam kalau masih menancap dalam.',
    ],
  );

  static const FirstAidScenario chestPainGuide = FirstAidScenario(
    id: 'chest',
    category: 'Darurat',
    offlineTag: 'Darurat',
    title: 'Nyeri Dada & Sesak Napas',
    triage: TriageLevel.emergency,
    summary:
        'Tanda bahaya di jantung atau pernapasan. Jangan tunggu lama, segera panggil bantuan medis 112 sekarang.',
    icon: Icons.monitor_heart_rounded,
    solidColor: AppColors.emergencyRed,
    liveCaption:
        'Dampingi korban duduk santai setengah bersandar, longgarkan baju yang ketat, dan langsung telepon 112.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Langsung hubungi 112 sekarang juga.',
        detail:
            'Sebutkan alamat lengkap, patokan tempat, dan keluhan utama korban.',
        durationBadge: 'Sekarang',
      ),
      FirstAidStep(
        number: '02',
        title: 'Bantu korban duduk bersandar dan longgarkan pakaiannya.',
        detail:
            'Buka kancing kerah atau ikat pinggang, dan jangan biarkan korban banyak bergerak.',
        durationBadge: 'Sambil Tunggu',
      ),
      FirstAidStep(
        number: '03',
        title: 'Cek napas dan kesadaran korban tiap menit.',
        detail:
            'Kalau korban tiba-tiba pingsan dan tidak bernapas, segera mulai tekan dada (CPR).',
        durationBadge: 'Pantau Terus',
      ),
    ],
    doNotList: [
      'JANGAN kasih makan atau minum saat korban sedang sesak berat.',
      'JANGAN biarkan korban menyetir sendiri ke rumah sakit.',
    ],
  );

  static const FirstAidScenario chokingGuide = FirstAidScenario(
    id: 'choking',
    category: 'Tersedak',
    offlineTag: 'Pernapasan',
    title: 'Tersedak Makanan / Benda',
    triage: TriageLevel.emergency,
    summary:
        'Jalan napas tersumbat butuh tindakan cepat dalam hitungan detik supaya korban bisa bernapas lagi.',
    icon: Icons.air_rounded,
    solidColor: AppColors.deepBlue,
    liveCaption:
        'Kalau korban tidak bisa batuk atau bersuara, tepuk punggungnya 5 kali lalu tekan perut ke atas 5 kali.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Tepuk punggung korban 5 kali dengan mantap.',
        detail:
            'Bungkukkan sedikit badan korban ke depan, lalu tepuk di antara dua tulang belikat.',
        durationBadge: '5x Tepuk',
      ),
      FirstAidStep(
        number: '02',
        title: 'Tekan perut tepat di atas pusar ke arah dalam & atas 5 kali.',
        detail:
            'Berdiri di belakang korban, lingkarkan tangan, kepalkan satu tangan di atas pusar lalu tarik cepat ke atas.',
        durationBadge: '5x Tekan',
      ),
      FirstAidStep(
        number: '03',
        title: 'Ulangi bergantian dan panggil 112 kalau belum keluar.',
        detail:
            'Kalau korban sampai pingsan dan tidak bernapas, baringkan lalu mulai tekan dada (CPR).',
        durationBadge: 'Darurat',
      ),
    ],
    doNotList: [
      'JANGAN korek mulut korban secara paksa kalau bendanya tidak terlihat.',
      'JANGAN paksa minum air saat korban masih tersedak.',
    ],
  );

  static const FirstAidScenario faintingGuide = FirstAidScenario(
    id: 'fainting',
    category: 'Pingsan',
    offlineTag: 'Pernapasan',
    title: 'Pingsan & Lemas Mendadak',
    triage: TriageLevel.caution,
    summary:
        'Korban sempat tidak sadar tapi masih bernapas normal. Bantu aliran darah ke kepala dan jaga jalan napasnya.',
    icon: Icons.accessibility_new_rounded,
    solidColor: AppColors.cyanBlue,
    liveCaption:
        'Baringkan korban di tempat datar yang aman, ganjal kedua kakinya sedikit ke atas, dan cek napasnya.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Panggil korban dan pastikan dadanya masih naik-turun bernapas.',
        detail: 'Perhatikan napasnya selama sekitar 10 detik dan longgarkan kerah baju.',
        durationBadge: '10 Detik',
      ),
      FirstAidStep(
        number: '02',
        title: 'Baringkan telentang lalu ganjal kaki agak tinggi (sekitar 30 cm).',
        detail: 'Bisa diganjal bantal atau tas agar darah lebih lancar ke otak.',
        durationBadge: 'Posisi',
      ),
      FirstAidStep(
        number: '03',
        title: 'Miringkan tubuhnya kalau muntah, dan hubungi 112 jika lewat 1 menit belum sadar.',
        detail: 'Posisi miring membantu cairan keluar supaya tidak masuk ke saluran napas.',
        durationBadge: '1 Menit',
      ),
    ],
    doNotList: [
      'JANGAN siram wajah atau menampar pipi korban untuk membangunkan.',
      'JANGAN beri minum sebelum korban benar-benar sadar penuh.',
    ],
  );

  static const FirstAidScenario cprGuide = FirstAidScenario(
    id: 'cpr',
    category: 'Tekan Dada (CPR)',
    offlineTag: 'Darurat',
    title: 'Tekan Dada Saat Tidak Bernapas (CPR)',
    triage: TriageLevel.emergency,
    summary:
        'Untuk korban yang tidak sadar dan tidak bernapas normal. Tekan dada segera agar darah tetap mengalir ke otak.',
    icon: Icons.favorite_rounded,
    solidColor: AppColors.emergencyRed,
    liveCaption:
        'Tekan kuat dan cepat di tengah dada sekitar 2 kali per detik sambil menunggu tim 112 datang.',
    steps: [
      FirstAidStep(
        number: '01',
        title: 'Pastikan sekitar aman lalu telepon 112 pakai speaker.',
        detail:
            'Minta orang lain membantu menelepon 112 atau mencari alat kejut jantung (AED) jika ada.',
        durationBadge: 'Cepat',
      ),
      FirstAidStep(
        number: '02',
        title: 'Tekan di tengah dada sedalam 5–6 cm dengan ritme cepat.',
        detail:
            'Tumpuk kedua tangan lurus, tekan sekitar 100–120 kali per menit (sekitar 2 tekanan tiap detik).',
        durationBadge: '100-120/mnt',
      ),
      FirstAidStep(
        number: '03',
        title: 'Jangan berhenti menekan sampai bantuan medis tiba.',
        detail:
            'Kalau ada penolong lain, bergantian tiap 2 menit supaya tekanan tetap kuat.',
        durationBadge: 'Terus',
      ),
    ],
    doNotList: [
      'JANGAN ragu menekan cukup dalam karena takut tulang sakit.',
      'JANGAN berhenti menekan dada lebih dari 10 detik.',
    ],
  );

  static const List<FirstAidScenario> offlineGuides = [
    burnGuide,
    chokingGuide,
    faintingGuide,
    cutGuide,
    cprGuide,
    chestPainGuide,
  ];

  static const List<String> offlineCategories = [
    'Semua',
    'Luka',
    'Pernapasan',
    'Darurat',
  ];

  static const List<String> conditionOptions = [
    'Luka Bakar',
    'Luka Sayat / Berdarah',
    'Tersedak',
    'Pingsan / Lemas',
    'Nyeri Dada / Sesak Napas',
    'Tidak Sadar / Tidak Bernapas',
    'Lainnya',
  ];

  static const List<String> consciousnessOptions = [
    'Sadar Penuh',
    'Pusing / Lemas',
    'Tidak Sadar',
  ];

  static const List<EmergencyContactItem> emergencyContacts = [
    EmergencyContactItem(
      number: '112',
      label: 'Darurat',
      description: 'Nomor darurat nasional bebas pulsa 24 jam.',
      icon: Icons.phone_in_talk_rounded,
      color: AppColors.emergencyRed,
    ),
    EmergencyContactItem(
      number: '119',
      label: 'Ambulans',
      description: 'Bantuan medis darurat & ambulans Kemenkes.',
      icon: Icons.local_hospital_rounded,
      color: AppColors.primaryBlue,
    ),
    EmergencyContactItem(
      number: '113',
      label: 'Damkar',
      description: 'Pemadam kebakaran, evakuasi & penyelamatan.',
      icon: Icons.local_fire_department_rounded,
      color: AppColors.deepBlue,
    ),
  ];
}
