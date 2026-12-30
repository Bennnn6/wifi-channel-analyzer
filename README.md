# WiFi Channel & Signal Analyzer

Aplikasi Android (Flutter) untuk memindai WiFi sekitar, melihat kepadatan channel, dan memilih channel router yang paling lengang. Semua proses berjalan di HP, tanpa server. Izin internet hanya dipakai di tab Alat: ping ke 8.8.8.8 dan mencari perangkat di jaringan lokal.

## Fitur

- Ringkasan: kekuatan WiFi yang dipakai dan channel yang disarankan, dalam bahasa sehari-hari.
- Daftar jaringan: SSID, BSSID, RSSI, frekuensi, channel, lebar channel, dan keamanan.
- Filter pita (Semua, 2.4 GHz, 5 GHz) dan pencarian SSID.
- Grafik spektrum dengan nama jaringan, dan jumlah jaringan per channel.
- Rekomendasi channel berdasarkan jumlah AP, rata-rata RSSI empat scan terakhir, dan besar overlap.
- Sinyal langsung untuk WiFi yang sedang dipakai, diperbarui tiap 2 detik, plus saran pindah channel.
- Router sendiri otomatis dikecualikan dari hitungan interferensi. Pilihan manual tersimpan.
- Cek koneksi: ping ke router dan internet untuk mencari letak masalahnya.
- Pencari perangkat di WiFi yang sama, dan pintasan ke halaman router.
- Catatan sinyal tiap ruangan untuk menemukan titik lemah.
- Mode terang dan gelap mengikuti setelan HP.
- Riwayat sinyal per AP, urutan daftar, dan ekspor hasil scan ke CSV.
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
  main.dart                          navigasi empat tab dan siklus hidup aplikasi
  models/wifi_ap.dart                data AP, konversi frekuensi ke channel
  models/wifi_connection.dart        koneksi yang sedang dipakai HP
  models/ping_result.dart            hasil ping ke router atau internet
  models/network_device.dart         perangkat yang ditemukan di jaringan
  models/room_reading.dart           catatan sinyal satu ruangan
  services/wifi_scanner_service.dart izin, scan, auto-refresh
  services/channel_analyzer.dart     skor interferensi dan rekomendasi
  services/channel_advice.dart       saran untuk channel router sendiri
  services/connection_monitor.dart   sinyal langsung tiap 2 detik
  services/signal_history.dart       riwayat dan rata-rata RSSI
  services/scan_throttle.dart        kuota 4 scan per 2 menit
  services/own_router_store.dart     menyimpan pilihan "router saya"
  services/ap_query.dart             filter dan urutan daftar AP
  services/scan_csv.dart             format ekspor CSV
  services/network_check.dart        cek koneksi dan letak masalahnya
  services/pinger.dart               menjalankan ping bawaan Android
  services/device_scanner.dart       mencari perangkat di WiFi yang sama
  services/room_log.dart             simpan dan urutkan catatan ruangan
  services/device_settings.dart      jembatan ke kode Android (Kotlin)
  screens/                           Ringkasan, Jaringan, Grafik, Alat, Panduan
  widgets/                           kartu, grafik, dan indikator
  theme/                             warna untuk mode terang dan gelap
assets/fonts/                        font Barlow (SIL Open Font License)
test/                                tes logika dan tampilan
```

## Izin Android

| Izin | Alasan |
| --- | --- |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Diwajibkan Android untuk memindai WiFi |
| `ACCESS_WIFI_STATE`, `CHANGE_WIFI_STATE` | Membaca hasil scan dan memicu scan |
| `INTERNET` | Cek koneksi dan mencari perangkat di jaringan lokal |

`NEARBY_WIFI_DEVICES` tidak dipakai karena tidak menggantikan izin lokasi untuk `startScan()` dan `getScanResults()`.
