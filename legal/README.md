# Build website NIVORA

Panduan untuk teman yang akan membangun **website marketing beserta demo interaktif** NIVORA, lalu menayangkannya melalui **Nginx dan Cloudflare Tunnel**. Demo berasal dari layar Flutter asli (`lib/demo/main_demo.dart`) dan memakai data contoh di browser. Build ini terpisah dari APK/AAB yang memakai `lib/main.dart`.

## 1. Persiapan

- Gunakan source project **lengkap**: `flutter_apk/` dan `backend/` harus berada dalam satu folder project. Skrip build menyinkronkan versi dokumen legal ke aplikasi dan backend.
- Pasang Flutter SDK **3.44.0** (termasuk Dart). Periksa dengan `flutter --version`.
- Pasang Python **3.9 atau lebih baru**. Periksa dengan `python3 --version`.
- Siapkan koneksi internet untuk mengunduh dependency pada build pertama.

Perintah di bawah ditulis untuk macOS/Linux. Di Windows, gunakan WSL atau terminal yang menyediakan `python3` dan Flutter di `PATH`.

## 2. Build di komputer sendiri

Mulai dari akar project NIVORA:

```sh
cd flutter_apk
flutter pub get
python3 legal/scripts/build.py
```

Build berhasil jika muncul `Build selesai: 7 halaman`. Hasil lengkap ada di **`flutter_apk/legal/dist/`**. Skrip akan membuat halaman marketing dan legal (termasuk FAQ), membangun Flutter web, menyalin demo ke `dist/flutter-demo/`, serta memeriksa tautan lokal. Jangan hanya menjalankan `flutter build web`: perintah itu tidak merakit seluruh website.

Pastikan file penting tersedia:

```sh
test -s legal/dist/index.html
test -s legal/dist/flutter-demo/index.html
test -s legal/dist/flutter-demo/main.dart.js
```

Lihat hasilnya secara lokal dari folder `flutter_apk/`:

```sh
python3 -m http.server 8765 --directory legal/dist
```

Buka `http://localhost:8765/` dan `http://localhost:8765/flutter-demo/`. Keduanya harus tampil. Hentikan server dengan `Ctrl+C`. Jangan membuka HTML lewat `file://`; Flutter web perlu dilayani melalui HTTP.

## 3. Salin hasil build ke server

Yang dipindahkan ke server adalah **isi `legal/dist/`**, bukan folder source `legal/`. Contoh dari komputer build (ganti `USER` dan `SERVER`):

```sh
rsync -av legal/dist/ USER@SERVER:~/nivora-site/
```

Di server, salin file tersebut ke direktori yang akan dibaca Nginx:

```sh
sudo mkdir -p /var/www/nivora
sudo cp -a ~/nivora-site/. /var/www/nivora/
```

Periksa bahwa `/var/www/nivora/index.html` dan `/var/www/nivora/flutter-demo/index.html` ada. Pengguna proses Nginx harus bisa membaca direktori dan file tersebut.

## 4. Nginx sebagai origin website

Contoh server block jika `cloudflared` dan Nginx berjalan di **server yang sama**. Simpan sebagai konfigurasi site Nginx dan aktifkan sesuai tata letak Nginx di server:

```nginx
server {
    listen 127.0.0.1:8080;
    server_name _;
    root /var/www/nivora;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
}
```

Nginx melayani file statis hasil build. Demo ini tidak membutuhkan proses Flutter atau backend yang berjalan di server. Jika port `8080` sudah dipakai, pilih port lokal lain dan samakan dengan pengaturan Tunnel. Periksa konfigurasi lalu muat ulang Nginx:

```sh
sudo nginx -t
sudo systemctl reload nginx
```

Uji origin **sebelum** mengatur Cloudflare:

```sh
curl -I http://127.0.0.1:8080/
curl -I http://127.0.0.1:8080/flutter-demo/
curl -I http://127.0.0.1:8080/flutter-demo/main.dart.js
```

Ketiganya harus memberi status `200`. Jika Nginx dipasang di host/container lain, gunakan alamat origin yang dapat diakses oleh `cloudflared`; `localhost` hanya berlaku jika kedua proses berbagi jaringan host.

## 5. Hubungkan Cloudflare Tunnel

Pada Tunnel yang sudah dibuat di Cloudflare, tambahkan **published application route / public hostname** untuk domain website, misalnya `www.domainmu.com`, dengan service URL **`http://127.0.0.1:8080`**. Arahkan **seluruh path** ke origin ini supaya `/flutter-demo/` dan asetnya ikut diteruskan. Jalankan konektor `cloudflared` di server yang dapat mencapai Nginx. Cloudflare akan menyediakan HTTPS publik; contoh origin di atas tetap HTTP lokal. Lihat [panduan Cloudflare Tunnel](https://developers.cloudflare.com/tunnel/get-started/) dan [routing ke origin HTTP](https://developers.cloudflare.com/tunnel/concepts/routing/).

Sesudah route aktif, buka `https://www.domainmu.com/` serta `https://www.domainmu.com/flutter-demo/`. Ganti domain contoh dengan domain sebenarnya. Jika origin lokal `200` tetapi URL publik `404`, periksa hostname, route Tunnel, dan apakah trafik masih diarahkan ke deploy Netlify lama.

## Jika sementara masih memakai Netlify

Untuk upload manual ke **site Netlify yang sama**, unggah **folder `flutter_apk/legal/dist/`**, bukan `legal/`. Akar unggahan harus langsung berisi `index.html` dan `flutter-demo/`. Tunggu hingga deploy terbaru berstatus `Published`. Unggahan folder sumber `legal/` membuat iframe mencari `/flutter-demo/` pada tempat yang salah sehingga muncul “Page not found”.

Jika site dihubungkan ke Git, [`netlify.toml`](../../netlify.toml) di akar project memakai base `flutter_apk`, build command `bash legal/scripts/netlify-build.sh`, dan publish directory `legal/dist`. Konfigurasi Netlify ini tidak diperlukan untuk server Nginx.

## Mengubah konten

- Halaman marketing: `legal/templates/home.html` dan `legal/landing.css`.
- Dokumen legal, kontak, dan versi: `legal/documents.json`; gaya dokumen: `legal/styles.css`.
- Demo: `lib/demo/` dan komponen Flutter yang dipakainya.
- Tangkapan layar di halaman marketing: `legal/assets/flutter-*.png`.

Jalankan ulang **build lengkap** sesudah perubahan. `legal/index.html` dibuat ulang dari template saat build, jadi ubah templatenya. Bila versi dokumen legal berubah, rilis aplikasi dan backend dengan versi yang sama. Sebelum publikasi, cocokkan harga paket, kontak, dan isi dokumen dengan keadaan operasional.
