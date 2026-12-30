# WiFi Channel & Signal Analyzer

Aplikasi Android (Flutter) untuk memindai WiFi sekitar, melihat kepadatan channel, dan memilih channel router yang paling lengang. Semua proses berjalan di HP, tanpa server dan tanpa izin internet pada build release.

## Fitur

- Daftar AP: SSID, BSSID, RSSI, frekuensi, channel, lebar channel, dan keamanan.
- Filter pita (Semua, 2.4 GHz, 5 GHz) dan pencarian SSID.
- Grafik spektrum per AP dan jumlah AP per channel.
- Rekomendasi channel berdasarkan jumlah AP, RSSI, dan besar overlap.
- Auto-refresh tiap 30 detik dengan tombol Jeda/Lanjutkan.
- Panduan langsung saat izin ditolak, lokasi mati, WiFi mati, atau kuota scan habis.

## Build APK

### Cara A: GitHub Actions (tanpa memasang Flutter)

1. Push proyek ini ke branch `main`.
2. Buka tab **Actions** di GitHub, lalu pilih run **Build APK** terbaru.
3. Unduh artifact `wifi-analyzer-apk` dan ekstrak. Isinya `app-release.apk`.

### Cara B: di laptop

Butuh Flutter 3.50 atau lebih baru, Android SDK, dan JDK 17. Jalankan `flutter doctor` untuk memastikan semuanya siap.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

Hasilnya ada di `build/app/outputs/flutter-apk/app-release.apk`.

## Pasang ke HP

1. Kirim `app-release.apk` ke HP lewat USB, Google Drive, atau WhatsApp.
2. Buka file itu dari aplikasi My Files, lalu izinkan pemasangan dari sumber tersebut.
3. Di HP Samsung, bila pemasangan diblokir, matikan sementara **Auto Blocker** di Setelan > Keamanan dan privasi. Nyalakan lagi setelah selesai.
4. Buka aplikasi, izinkan **Lokasi** dengan opsi **Akurat**, dan pastikan Lokasi serta WiFi menyala.

Alternatif lewat kabel USB dengan USB debugging aktif: `flutter install --release`.

Bila muncul "Aplikasi tidak terpasang" saat memperbarui, hapus dulu versi lama. APK dari GitHub Actions memakai debug key yang berbeda di setiap build.

## Struktur

```
lib/
  main.dart                          navigasi tiga tab dan siklus hidup aplikasi
  models/wifi_ap.dart                data AP, konversi frekuensi ke channel
  services/wifi_scanner_service.dart izin, scan, auto-refresh
  services/channel_analyzer.dart     skor interferensi dan rekomendasi
  services/scan_throttle.dart        kuota 4 scan per 2 menit
  services/device_settings.dart      status WiFi dan pintasan ke Setelan
  screens/                           Dashboard, Grafik, Info
  widgets/                           kartu, grafik, dan indikator
  theme/                             warna dan tema gelap
test/                                tes konversi, analisis, dan kuota scan
```

## Izin Android

| Izin | Alasan |
| --- | --- |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Diwajibkan Android untuk memindai WiFi |
| `ACCESS_WIFI_STATE`, `CHANGE_WIFI_STATE` | Membaca hasil scan dan memicu scan |

`NEARBY_WIFI_DEVICES` tidak dipakai karena tidak menggantikan izin lokasi untuk `startScan()` dan `getScanResults()`.
