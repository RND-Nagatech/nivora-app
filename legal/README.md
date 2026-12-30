# Legal NIVORA

Halaman utama adalah landing pemasaran NIVORA. Ubah `templates/home.html` dan `landing.css` untuk mengeditnya. Jalankan `python3 legal/scripts/sync.py` dari root untuk menyalin template ke `index.html`.

Demo interaktif memuat **aplikasi Flutter asli** lewat iframe dari `flutter_apk/lib/demo/main_demo.dart`. Widget, navigasi, dan gaya berasal dari source APK yang sama. `DemoApiClient` menggantikan transport API dengan data contoh di memori; tidak ada kredensial atau perubahan pada backend utama. Ringkasan penjualan dan laporan demo dihitung dari riwayat pengecekan contoh, sedangkan nilai penitipan tetap terpisah. Perubahan contoh hilang saat iframe dimuat ulang. Printer Bluetooth tidak tersedia di browser. Foto di hero dan bagian Cara Kerja adalah tangkapan layar dari build Flutter demo, disimpan di `assets/flutter-*.png`.

Untuk membangun dan memeriksa situs statis, jalankan `python3 legal/scripts/build.py` dari root repository. Perintah ini memerlukan Flutter SDK, membangun target web demo, menyalinnya ke `legal/dist/flutter-demo/`, lalu memeriksa tautan lokal. Hasil situs berada di `legal/dist`. Di Netlify, sediakan Flutter SDK pada build environment, gunakan `legal` sebagai base directory, `python3 scripts/build.py` sebagai build command, dan `dist` sebagai publish directory. Harga paket di halaman utama mengikuti katalog awal dan perlu diperbarui bila harga resmi berubah.

Dokumen legal website dan aplikasi memakai sumber bersama `documents.json`.
Ubah isi, kontak dan versi di sana, lalu jalankan `python3 legal/scripts/sync.py` dari root repository. Commit hasil HTML dan salinan aset Flutter bersama perubahan sumber. Gaya web berada di `styles.css`.

Untuk unggah manual, unggah **isi `legal/dist`**, termasuk folder `flutter-demo`. Halaman tersedia di `/`, `/syarat-dan-ketentuan/`, `/kebijakan-privasi/`, `/support/`, dan `/hapus-akun/`.

Kontak mengikuti NALARA atas permintaan pemilik proyek. Penghapusan akun dari aplikasi dilakukan langsung setelah verifikasi password. Email dukungan menjadi jalur bantuan bila pengguna tidak dapat masuk. Sebelum publikasi, tetapkan dan tulis periode retensi salinan cadangan server serta cocokkan informasi penyedia eksternal dengan operasi nyata. Tinjau dokumen bersama penasihat hukum sesuai kebutuhan. Referensi umum mencakup UU 27/2022 dan PP 71/2019.

Referensi untuk peninjauan dokumen

- [UU 27 Tahun 2022 tentang Pelindungan Data Pribadi](https://peraturan.bpk.go.id/Details/229798/uu-no-27-tahun-2022)
- [PP 71 Tahun 2019 tentang Penyelenggaraan Sistem dan Transaksi Elektronik](https://peraturan.bpk.go.id/Details/122030/pp-no-71-tahun-2019)

Naikkan `version` ketika ketentuan berubah, jalankan sinkronisasi, lalu rilis backend dan aplikasi dengan versi yang sama. Backend menolak registrasi dari versi dokumen yang sudah tidak berlaku.
