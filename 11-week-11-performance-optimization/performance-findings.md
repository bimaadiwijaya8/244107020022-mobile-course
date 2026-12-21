# Temuan Profiling Performansi

## Lingkungan

- Aplikasi: MeatFresh AI
- Flutter: profile mode
- Target: Chrome
- Skenario: buka Riwayat, scroll cepat, buka detail, kembali, refresh, navigasi bolak-balik

## Temuan Minimum Sebelum Optimasi

1. **Rebuild widget berlebihan**
   - Area header/Badge status dapat membangun ulang bersama provider status server.
   - Kartu riwayat menampilkan dekorasi dan gambar dalam satu subtree, sehingga repaint lebih luas dari area yang berubah.
   - Mitigasi: `Consumer` terlokalisasi pada badge status, `_CoachMarkDots` diekstrak, dan `RepaintBoundary` ditambahkan pada kartu.

2. **Decode gambar berukuran berlebihan**
   - Thumbnail riwayat sebelumnya hanya memiliki cache decode `cacheWidth`, tanpa `cacheHeight` atau `gaplessPlayback`.
   - Mitigasi: `cacheWidth: 160`, `cacheHeight: 160`, dan `gaplessPlayback: true`.

3. **Daftar panjang membangun seluruh item**
   - Riwayat menyediakan daftar lengkap ke UI meskipun hanya sebagian kecil yang terlihat.
   - Mitigasi: pagination lokal 20 item dan trigger saat scroll mendekati 200 px sebelum akhir.

4. **HTTP berulang tanpa retry atau respons terkompresi**
   - Pembacaan server dapat mengalami timeout atau status 502/503/504 tanpa mekanisme retry.
   - Respons JSON belum memanfaatkan GZip.
   - Mitigasi: retry Dio untuk connection error dan HTTP 502/503/504; GZip middleware FastAPI dengan batas 1 KB.

## Optimasi yang Diterapkan

- Const dan metode bernama pada interaksi tekan.
- Ekstraksi `_CoachMarkDots` dari widget besar.
- `RepaintBoundary` pada item riwayat dan kartu hasil.
- Pagination/lazy loading pada Riwayat.
- CacheWidth/cacheHeight thumbnail.
- Consumer terpisah pada status server.
- Retry dan GZip.
- Cache/fallback SQLite pada riwayat.

## Verifikasi Profiling

Skenario verifikasi harus sama persis dengan baseline:

1. Buka Riwayat.
2. Scroll dari atas ke bawah secara cepat.
3. Buka satu kartu detail.
4. Kembali ke Riwayat.
5. Jalankan pull-to-refresh.
6. Navigasikan Beranda -> Pindai -> Riwayat lima kali.

Nilai frame merah/kuning dan frame time tidak ditulis sebelum pengukuran manual karena DevTools belum terhubung ke VM Service aplikasi. Angka tersebut harus diisi dari Record/Stop pada sesi profile nyata.

## Memory Profiling

Ambil snapshot Heap pada halaman Riwayat, lakukan navigasi detail dan kembali lima kali, lalu ambil snapshot lagi.

Pemeriksaan lifecycle:

- `ShellScreen`: `PageController`, route animation listeners, dan observer dilepas pada `dispose()`.
- `HistoryScreen`: `ScrollController` dilepas serta disposed.
- `CaptureViewfinder`: timer fokus dibatalkan pada `dispose()`.
- `CaptureScreen`: camera controller, pulse controller, lifecycle observer, dan overlay dibersihkan pada `dispose()`.
- `SplashScreen`: timer dibatalkan; controller dihentikan/dilepas.
- `CoachMarkOverlay`: listener ukuran/overlay diperiksa dan overlay dibuang pada lifecycle state.

Belum ada bukti Heap yang terukur; navigasi 5x dan perbandingan snapshot wajib dilakukan manual di DevTools Memory.

## Screenshot

Simpan hasil record di folder [screenshots](../screenshots):

- `before-profile.png`
- `after-profile.png`
- `memory-before.png`
- `memory-after.png`
