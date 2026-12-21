# Panduan Profiling Performansi Flutter

## Persiapan

Jalankan aplikasi dalam mode profile agar pengukuran mendekati build production:

```powershell
cd MobileApps
flutter run --profile --dart-define-from-file=env.json
```

Untuk menjalankan target Chrome yang tersedia di lingkungan ini:

```powershell
flutter run -d chrome --profile --dart-define-from-file=env.json
```

Jangan menjalankan profiling dengan mode debug untuk hasil yang akurat.

## Membuka DevTools

1. Tekan `P` saat Flutter DevTools belum terbuka otomatis.
2. Jalankan aplikasi dan buka halaman yang akan diuji.
3. Gunakan DevTools dengan alur berikut:

```text
flutter run --profile
# atau
flutter run -d chrome --profile
# tekan P untuk membuka DevTools
```

## Tab Performance

Gunakan **Record** saat menjalankan aktivitas normal: scroll, navigasi tab, membuka riwayat, memilih gambar, dan menjalankan klasifikasi.

- **Flame Chart:** cari frame merah sebagai frame yang lebih lama dan identifikasi widget/fungsi penyebabnya.
- **Timeline Events:** periksa event build, layout, paint, GC, dan HTTP.
- **Frame Chart:** hijau berarti kurang dari 16 ms, kuning berarti 16-32 ms, dan merah berarti lebih dari 32 ms.
- **Track UI Thread:** temukan beban pada build/layout/paint.
- **Track Raster Thread:** temukan biaya decode gambar dan proses raster yang lama.

## Tab Memory

- **Heap Size:** total memori yang dialokasikan saat ini.
- **Used/External:** memori Dart dan data eksternal seperti gambar/texture.
- **GC Events:** lonjakan GC dapat menandakan alokasi berulang.
- **Snapshot:** ambil snapshot sebelum dan sesudah navigasi untuk membandingkan instance yang masih bertahan.
- **Leak Detection:** bandingkan kondisi sebelum dan sesudah navigasi untuk menemukan instance yang tidak dibuang.

## Alur Praktik

1. Jalankan aplikasi dengan `flutter run --profile --dart-define-from-file=env.json`.
2. Buka DevTools melalui Flutter CLI atau tekan `P`.
3. Klik **Record**, lalu gunakan aplikasi secara normal.
4. Klik **Stop** dan analisis frame merah atau kuning.
5. Buka Flame Chart dan identifikasi fungsi/widget paling lambat.
6. Perbaiki hot spot pada kode.
7. Ulangi pengukuran untuk memverifikasi peningkatan performa.

## Area yang Perlu Dipantau pada MeatFresh AI

- Build dan repaint layar Riwayat saat filter berubah.
- Decode dan rendering foto pada preview serta fullscreen image viewer.
- Penyimpanan lokal SQLite dan thumbnail riwayat.
- Permintaan upload `/predict/svm` dan pembacaan respons.
- Navigasi antar tab pada `ShellScreen`.
- Penyimpanan dan pelepasan gambar setelah hasil diklasifikasi.

## Optimasi yang Sudah Diterapkan

- Widget interaktif menggunakan callback metode bernama pada `PressableScale` untuk mengurangi closure baru saat build.
- Item riwayat dan kartu hasil menggunakan `RepaintBoundary` agar area yang tidak berubah tidak ikut digambar ulang.
- Dots indikator Coach Mark dipisahkan menjadi widget `StatelessWidget` kecil dan terfokus.
- Status server pada Beranda dibungkus `Consumer` agar pembaruan status hanya membangun badge, bukan seluruh layar.
- Widget kartu telah mempertahankan constructor `const` pada data yang tidak berubah.
- Riwayat menerapkan lazy pagination 20 item per halaman dan memuat halaman berikutnya mendekati akhir scroll.
- Thumbnail riwayat menggunakan `cacheWidth`, `cacheHeight`, dan `gaplessPlayback` untuk mengurangi biaya decode dan flicker.
- Riwayat tetap dapat memakai data SQLite saat refresh jaringan gagal (stale/local cache).
- Dio memiliki retry otomatis untuk connection error serta HTTP 502, 503, dan 504.
- FastAPI menggunakan GZip middleware untuk respons JSON di atas 1 KB dan mobile mengirim `Accept-Encoding: gzip`.

## Hasil Praktikum

Temuan lengkap, checklist skenario, status lifecycle, dan panduan Heap Snapshot tersedia di
[docs/performance-findings.md](docs/performance-findings.md).

Bukti gambar wajib disimpan pada folder [screenshots](screenshots):

- `before-profile.png`
- `after-profile.png`
- `memory-before.png`
- `memory-after.png`
