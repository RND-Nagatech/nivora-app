# Build AAB NIVORA

Jalankan dari folder `flutter_apk/` di macOS atau Linux. Siapkan Flutter, Python 3, JDK dengan `jarsigner`, `unzip`, `shasum`, konfigurasi Firebase Android, serta upload key dan `android/key.properties` yang sudah disiapkan untuk Play Console. Simpan upload key dan password secara privat.

```sh
cd flutter_apk
./scripts/release_aab.sh
```

Masukkan URL HTTPS backend produksi saat diminta. Bisa juga mengaturnya sebelum menjalankan skrip:

```sh
export NIVORA_API_BASE_URL=https://api.domainmu.com
./scripts/release_aab.sh
```

Ganti domain contoh dengan domain API produksi yang sebenarnya. Skrip memeriksa URL, konfigurasi Firebase, dan upload key sebelum mengubah versi.

Pilih **1 Major**, **2 Minor**, **3 Patch**, atau **4 Build versi saat ini**. Contoh jika versi awal `0.1.0+1`.

| Pilihan | Hasil |
| --- | --- |
| Major | `1.0.0+2` |
| Minor | `0.2.0+2` |
| Patch | `0.1.1+2` |
| Versi saat ini | `0.1.0+1` |

Angka setelah `+` adalah build number Android. Setiap kenaikan versi menambah satu build number. Pastikan build number lebih tinggi dari semua AAB yang sudah diunggah ke Play Console. Versi dan build number juga tampil di **Lainnya → Tentang Aplikasi**, di bawah Business Management Platform.

Jika berhasil, AAB bertanda tangan tersedia di `build/app/outputs/bundle/release/app-release.aab`. Skrip memeriksa tanda tangan dan menampilkan SHA-256. Jika build gagal, perubahan versi tetap tersimpan. Perbaiki penyebabnya lalu pilih **4** untuk membangun ulang versi yang sama.

Jika izin eksekusi ditolak, jalankan `chmod +x scripts/release_aab.sh` atau `bash scripts/release_aab.sh`. Untuk mengecek konfigurasi tanpa mengubah versi, jalankan `bash scripts/build_play_aab.sh --check` setelah mengatur `NIVORA_API_BASE_URL`.
