# Aku Bantu — Pertolongan Pertama AI

Aplikasi Flutter pertolongan pertama darurat berbasis Gemini AI untuk **Android** dan **Web**.

## Integrasi Gemini API

Aplikasi terhubung langsung secara real-time dengan Gemini API `v1beta` lintas platform (Android & Web):

- **Model Ringan & Cepat (`gemini-3.5-flash-lite`)** — `lib/services/gemini_api_service.dart`
  - **Cek Luka / Kondisi** (foto kamera & ketik keluhan) dan **Catatan Kondisi Cepat** di Beranda untuk respons cepat dan hemat kuota.
  - **Cek Obat (OCR)** (foto kemasan/strip obat & ketik nama obat) dengan klasifikasi golongan obat BPOM.
  - **Ringkasan Pasca-Live** yang diekstrak langsung dari transkrip dan konteks diagnosa sesi Panggilan Darurat AI.
  - `gemini-3.8-flash` dipakai sebagai cadangan saat model utama tidak tersedia atau ditolak karena konfigurasi model.
- **Live API WebSocket (`gemini-4-live`)** — `lib/services/gemini_live_service.dart` & `lib/services/live_audio_bridge.dart`
  - Streaming audio dupleks penuh di Android (`16 kHz` PCM mikrofon -> `24 kHz` PCM speaker), pengiriman frame kamera berkala (`image/jpeg`), dan chat teks cepat real-time.
- **Penyimpanan Konfigurasi Lintas Platform** — `lib/services/gemini_config_service.dart`
  - Android: `SharedPreferences` / Gradle `resValue` / `--dart-define`.
  - Web: `window.localStorage` / `--dart-define=GEMINI_API_KEY=...` (serta opsional `--dart-define=GEMINI_API_BASE_URL=...`).

## Build & Jalankan

```bash
# Android APK
flutter build apk --release --dart-define=GEMINI_API_KEY=AIza...

# Website
flutter build web --release --dart-define=GEMINI_API_KEY=AIza...
```

Atau ketuk badge **24/7 SIAGA** di Beranda untuk menyimpan dan menguji API key langsung di perangkat/browser.

## Uji API Gemini langsung

Pengujian ini mengirim contoh sintetis ke Gemini dan dapat menggunakan kuota API.
Key dibaca dari `GEMINI_API_KEY` atau `android/local.properties` dan tidak dicetak.
Di PowerShell, jalankan dari folder proyek

```powershell
$env:GEMINI_REAL_DIAGNOSTICS = '1'
flutter test --no-pub test/gemini_real_diagnostic_test.dart --reporter expanded
Remove-Item Env:GEMINI_REAL_DIAGNOSTICS
```

Tanpa variabel tersebut, pengujian langsung dilewati oleh `flutter test` biasa.
