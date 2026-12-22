# Aku Bantu — Pertolongan Pertama Berbantuan AI

Aku Bantu adalah aplikasi Flutter untuk Android dan Web yang membantu pengguna memahami langkah awal pertolongan pertama. Aplikasi menerima cerita atau foto kondisi, membantu membaca informasi pada kemasan obat, menyediakan percakapan AI Live, dan menampilkan panduan dasar yang tetap tersedia tanpa internet.

> **Catatan keselamatan:** Aku Bantu bukan alat diagnosis dan bukan pengganti dokter atau tenaga medis. Untuk keadaan darurat, hubungi layanan darurat setempat.

## Tim SiagaAI

- Muhamad Firmansyah
- Muhammad Fahry Alfian T

## Fitur Utama

- **Analisis kondisi/luka:** pengguna dapat mengetik keluhan atau mengirim foto. Hasil berisi tingkat urgensi, ringkasan, langkah pertolongan, dan hal yang perlu dihindari.
- **Cek obat:** pengguna dapat memotret kemasan atau mencari dengan mengetik nama obat. AI membantu membaca nama, dosis, bentuk, golongan, kegunaan, dan peringatan. Hasil perlu dicocokkan dengan label atau apoteker.
- **Panggilan AI Live:** mengirim suara, cuplikan kamera, atau teks selama sesi untuk mendapat arahan langsung. Setelah sesi diakhiri, aplikasi dapat menyusun ringkasan percakapan.
- **Panduan offline:** enam panduan pertolongan dasar tersimpan di aplikasi dan bisa dibuka tanpa internet.
- **Catatan Kondisi Cepat:** formulir ringkas yang dapat dikirim ke analisis AI atau disalin bersama nomor darurat.

## Alur Program

1. **Aplikasi dibuka.** Aplikasi memuat pengaturan layanan dan, pada pemakaian pertama, menampilkan informasi privasi serta meminta persetujuan.
2. **Pengguna memilih fitur.** Input dapat berupa teks, foto, suara, atau panduan offline.
3. **Aplikasi memproses input.** Panduan offline dibaca langsung dari aplikasi. Untuk fitur AI, teks/foto dikirim melalui Cloudflare ke Gemini; sesi Live menggunakan koneksi WebSocket untuk suara, kamera, dan teks.
4. **Jawaban disusun.** Untuk analisis kondisi dan ringkasan, aplikasi meminta hasil terstruktur agar dapat menampilkan tingkat urgensi, ringkasan, langkah, dan larangan pada bagian yang sesuai.
5. **Pengguna menindaklanjuti.** Pengguna dapat mengikuti langkah, menyalin ringkasan, mengulang input, atau membuka panggilan darurat.

```mermaid
flowchart TD
    A[Beranda Aku Bantu] --> B{Pilih fitur}
    B --> C[Panduan offline]
    C --> H[Hasil fitur ditampilkan]
    B --> D[Analisis kondisi atau cek obat]
    D --> E[Cloudflare Worker]
    E --> F[Gemini API]
    F --> G[Hasil terstruktur]
    G --> H
    B --> I[Panggilan AI Live]
    I --> J[Cloudflare WebSocket ke Gemini Live]
    J --> K[Suara, kamera, dan teks]
    K --> L[Ringkasan sesi]
    L --> H
```

## Cara Menjalankan Aplikasi

### Prasyarat

- Flutter SDK **3.47.5** (versi yang digunakan workflow proyek).
- Java 17 dan Android SDK jika menjalankan atau membangun aplikasi Android.
- Chrome jika menjalankan versi Web.

### Ambil kode dan pasang dependensi

```bash
git clone https://github.com/mfhrylfn/teamsiagaai.git
cd teamsiagaai
flutter pub get
```

### Jalankan versi Web

```bash
flutter run -d chrome --dart-define=GEMINI_API_BASE_URL=https://aku-bantu.pages.dev
```

### Jalankan di perangkat Android

Hubungkan perangkat Android dengan USB debugging aktif, lalu jalankan:

```bash
flutter devices
flutter run -d <device-id> --dart-define=GEMINI_API_BASE_URL=https://aku-bantu.pages.dev
```

Ganti `<device-id>` dengan ID perangkat yang ditampilkan oleh `flutter devices`. Berikan izin kamera dan mikrofon saat mencoba fitur yang memerlukannya.

### Bangun APK Android

```bash
flutter build apk --release --target-platform android-arm64 --dart-define=GEMINI_API_BASE_URL=https://aku-bantu.pages.dev
```

APK hasil build berada di:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Konfigurasi AI dan Privasi

- APK dan Web yang dibangun dengan alamat di atas menggunakan proxy Cloudflare proyek. API key Gemini disimpan sebagai secret di Cloudflare, bukan ditulis ke README atau kode aplikasi.
- Untuk menggunakan API key sendiri, buka pengaturan melalui badge **24/7 SIAGA** di Beranda. Key disimpan pada perangkat atau browser yang digunakan.
- Fitur AI membutuhkan internet. Panduan offline tidak membutuhkan koneksi AI.
- Keluhan, foto, dan audio Live yang dikirim untuk pemrosesan dapat diteruskan ke Google Gemini. Baca informasi privasi di aplikasi sebelum menggunakan fitur tersebut.

## Model AI

- **Analisis kondisi, cek obat, dan ringkasan pasca-Live:** `gemini-3.5-flash-lite` dicoba terlebih dahulu; `gemini-3.8-flash` menjadi model cadangan untuk gangguan tertentu.
- **Panggilan Live:** `gemini-4-live` untuk percakapan suara dua arah, cuplikan kamera, dan teks.

## Unduh dan Coba

- **Website:** [Buka Aku Bantu](https://aku-bantu.pages.dev)
- **APK Android:** [Buka build APK terbaru yang berhasil](https://github.com/mfhrylfn/teamsiagaai/actions/runs/50876424880#artifacts). Pada bagian **Artifacts**, unduh `aku-bantu-release-apk-cloudflare`, ekstrak ZIP, lalu pasang `app-release.apk` di perangkat Android.

APK saat ini dibagikan sebagai artefak GitHub Actions, bukan sebagai GitHub Release. GitHub mungkin meminta pengguna masuk sebelum mengunduh artefak. Artefak build ini dijadwalkan kedaluwarsa pada **21 Maret 2027**.

