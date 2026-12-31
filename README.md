# NIVORA Flutter — Foundation

Project mobile Android/iOS sesuai [acuan Flutter](../README_FLUTTER.md), [DESIGN](../docs/DESIGN.md) dan keputusan Bloc pada DEC-022. Nama folder yang dipakai adalah `flutter_apk/` sesuai instruksi pengguna terbaru.

Landing pemasaran memuat Flutter web dari `lib/demo/main_demo.dart`. Entry ini memakai UI aplikasi asli dengan `DemoApiClient` dan printer kosong agar data simulasi tetap lokal di browser. Jalankan `python3 legal/scripts/build.py` dari folder `flutter_apk/` untuk membangun situs beserta demo. APK/AAB tetap memakai `lib/main.dart`.

## Isi foundation

- Entry `main.dart`, MaterialApp.router, locale Indonesia dan theme terpusat sesuai token NIVORA.
- GetIt, GoRouter serta fitur `splashscreen` dan `system_health` dengan data/domain/presentation dan Bloc/event/state terpisah.
- Route awal `/` menampilkan splashscreen pada instalasi awal/cache bersih; setelah intro selesai route awal `/login`. Health tetap tersedia pada route internal `/foundation`.
- Constants dan validasi compile-time `API_BASE_URL`, Dio dengan timeout, API client JSON object/list/null, PUT dan idempotency header eksplisit.
- Error backend mempertahankan message/code/requestId, secure-storage adapter dan session-generation guard pada request berautentikasi.
- Halaman foundation responsif dengan SafeArea, loading/error/retry dan tombol cek readiness backend. Home memakai ringkasan transaksi backend dan tidak menampilkan angka contoh.
- Source unit test untuk konfigurasi, HTTP fake dan Bloc. Counter demo template dihapus.

**Sudah tersedia:** setup nama usaha sederhana, katalog produk, Penitipan (daftar/tab status, filter ke backend, ringkasan aggregate, form create/edit draft/confirm, detail, pembatalan dan PDF bukti penitipan), serta menu Lainnya dengan Mitra Toko CRUD, profil usaha/struk, ubah password, Pengingat dari jadwal/expiry nyata, status/invoice Langganan, legal dan Hapus Akun langsung. **Belum tersedia:** harga titip per toko lengkap, inspeksi/settlement, penjadwalan push otomatis, checkout, dan adapter printer Bluetooth thermal khusus. Penitipan memakai toko/produk aktual dari API; ringkasan tidak memakai angka contoh.

## Produk

Tab Produk memakai `features/products/` dengan data/domain/presentation dan `ProductsBloc`. Saat belum ada produk, empty state memakai aset `assets/Empty State/Empty Produk.png` dan CTA Tambah Produk sesuai mockup. Akun baru mengisi nama usaha saat menekan tambah, lalu langsung menuju form. Form menggunakan galeri melalui `image_picker` dan menerima JPG/PNG maksimal 5 MB; iOS menyertakan deskripsi akses galeri di `Info.plist`. Angka pada chip harga daftar adalah harga referensi, bukan harga titip toko. Stok awal hanya saat produk dibuat; edit master tidak mengubah stok. Backend harus sudah dibuild dan dijalankan dengan index katalog yang disiapkan manual sesuai [README backend](../backend/README.md). Foto disimpan sementara di backend.

## Penitipan awal

Tab Penitipan membaca endpoint list/options dan memakai filter server untuk status, toko, periode, produk, serta pencarian. Tiga kartu ringkasan berasal dari aggregate backend; semantik confirmed-only adalah usulan DEC-035. Form memakai selector `AppSearchDropdown`, stok/harga efektif dari options, tanggal batch, quantity, catatan dan submit idempotent. `Simpan Draft` tidak mengubah stok; `Konfirmasi` meminta backend mem-posting stok/ledger atomik. Jika harga toko efektif belum ada, form meminta harga transaksi sesuai usulan DEC-036; harga referensi produk tidak dipakai otomatis. Jalankan command index manual pada [README backend](../backend/README.md) sebelum operasi write.

## Splashscreen dan login dasar

Layar pertama mengikuti mockup pengguna: canvas putih, `assets/Splashscrenn/logo.png`, wordmark NIVORA, tagline “Kelola Titip Jual Lebih Mudah & Teratur”, `assets/Splashscrenn/1.png`, tiga titik dan CTA hijau gradasi “Mulai”. SafeArea atas/bawah melindungi konten; AnnotatedRegion mengatur native status bar transparan dengan ikon gelap seperti NALARA. Jam/baterai/gesture tetap digambar OS. Artwork memakai contain; viewport pendek/font besar dapat menggulir konten.

Layar kedua mengikuti mockup berikutnya: logo/wordmark horizontal, ilustrasi asli `2.png`, judul “Kelola Produk Titip Jual”, deskripsi stok/penjualan, titik tengah aktif, tombol Lanjut dan Lewati. Artwork memakai contain dengan rasio asli; teks dan footer tetap dapat digulir pada layar pendek atau font besar.

Layar ketiga mengikuti mockup dengan aset `3.png`, judul “Pantau & Kelola Bisnis”, deskripsi laporan/pengingat/performa usaha, titik ketiga aktif dan CTA “Mulai Sekarang”. Sesuai instruksi pengguna, tidak ada tombol Lewati pada layar ketiga. Ilustrasi memakai rasio asli/contain dan konten tetap berada dalam SafeArea dengan scroll fallback.

Alur instalasi awal: `/` — Mulai → `/splashscreen/2` — Lanjut → `/splashscreen/3` — Mulai Sekarang → `/login`. Lewati hanya tersedia pada langkah 2 dan membuka `/login`. Kedua aksi menuju Login menyimpan penanda intro selesai di cache aplikasi. Buka ulang langsung ke Login; membersihkan cache mengulang intro. Lanjut memakai push agar system back kembali ke langkah sebelumnya; masuk login memakai go agar tidak menyisakan halaman splash di belakang login. Login berhasil membuka `/home` dengan guard Bloc; Daftar push `/register`. Home memuat dashboard nyata melalui API. Registrasi memanggil API dan kembali ke login setelah berhasil.

Konten lokal → repository domain → SplashscreenBloc → view/widgets. Step dipilih melalui factory parameter DI; Bloc menahan navigasi ganda. Listener mengakui navigasi setelah kembali dari push dan menghindari event ke Bloc yang sudah ditutup. Aset berada di `AppAssets`; native status-bar style berada di `AppSystemUi`. Domain bebas Flutter/Dio. Penanda intro disimpan di cache aplikasi, terpisah dari penyimpanan sesi; splash tidak membuat request API.

Fitur `login` kini memiliki data/domain/presentation dan Bloc event/state. UI mengikuti mockup, memakai ilustrasi Splashscrenn/1.png, validation, toggle password, Ingat saya, loading/error dan Daftar. Autentikasi memakai backend sungguhan; tidak ada adapter preview. Saat Login dibuka, token sesi lama dibersihkan dan pencabutan backend dicoba best effort, sehingga Home memerlukan login baru. Ingat saya menyimpan identifier/password login yang berhasil di OS secure storage untuk mengisi ulang form. Mematikan opsi menghapus credential tersimpan. Password tidak masuk state Bloc atau log. Detail kontrak/setup index/backend ada di [AUTHENTICATION.md](../docs/AUTHENTICATION.md).

## Struktur aktual

Tautan Daftar dan Lupa password pada login memakai `shared/widgets/plain_text_action.dart`: aksi teks hijau tanpa permukaan/border/splash tombol, tetap dengan button semantics dan target sentuh 48dp.

```text
lib/
├── main.dart
├── app.dart
├── routing/                       # app_router, app_routes
├── utils/                         # constants, app_assets, injector, theme, color
├── shared/
│   ├── errors/app_failure.dart
│   ├── network/                   # api_config, api_client, token_store
│   └── widgets/                   # app_surface, app_system_ui
├── features/splashscreen/          # data/domain/presentation; local content + Bloc + widgets
├── features/login/                # data/domain/presentation, auth/form/session Bloc
├── features/home/                  # dashboard data/domain/presentation dan Bloc
├── features/register/presentation/ # form registrasi nyata
└── features/system_health/
    ├── data/                      # remote source, mapper, repository impl
    ├── domain/                    # entity, repository contract, use case
    └── presentation/
        ├── bloc/                  # system_health_bloc/event/state.dart
        └── pages/foundation_page.dart
```

State management wajib `Bloc<Event, State>`, bukan Cubit. Event dikirim melalui `add`, handler `on<Event>` dan state immutable. Bloc halaman dibuat sebagai factory dan ditutup oleh BlocProvider. LoginBloc adalah singleton sesi milik aplikasi, memakai BlocProvider.value dan ditutup pemiliknya; RouterRefresh hanya adapter GoRouter, bukan state manager.

## Setup dan menjalankan secara manual

SDK saat fondasi diverifikasi: Flutter 3.44.0, Dart 3.12.0. Dependency dikunci di pubspec.lock; tidak melakukan Flutter upgrade atau dependency override untuk memaksa versi.

```sh
flutter pub get
```

Jalankan backend/MongoDB sesuai [README backend](../backend/README.md) terlebih dulu jika ingin mencoba koneksi. Untuk HP fisik pada jaringan lokal, alamat default development ada di `lib/utils/constants.dart`, saat ini `http://192.168.31.125:3200`. Prefix `/api/v1` ditambahkan otomatis. Jika IP laptop berubah, ubah `defaultValue` di file tersebut lalu jalankan ulang aplikasi. Cukup gunakan `flutter run -d <device-id>`.

Android emulator standar:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3200/api/v1
```

iOS simulator:

```sh
flutter run --dart-define=API_BASE_URL=http://localhost:3200/api/v1
```

Alamat lain dapat diberikan tanpa mengedit kode:

```sh
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3200/api/v1
```

Perangkat dan laptop harus dapat saling mengakses port backend. `localhost` pada HP adalah HP itu sendiri. Setelah mengganti alamat default atau dart-define lakukan restart/rebuild aplikasi; hot reload tidak mengubah konfigurasi compile-time. Build release memerlukan URL HTTPS melalui `API_BASE_URL`.

Jika alamat salah, tombol pemeriksaan menampilkan configuration error yang dapat ditindaklanjuti. App tetap menampilkan UI, tidak tertahan selamanya di splash. Tombol ini memanggil `GET /api/v1/health/ready`; hasil sukses hanya setelah respons API menyatakan MongoDB siap.

## Kontrak transport dan auth

### Log API saat debug

`pretty_dio_logger` 1.4.0 terpasang pada satu Dio di injector melalui `shared/network/debug_network_logging.dart`. Hanya aktif dalam `kDebugMode`; Profile/Release tidak memasang interceptor log. Console menampilkan method, URL tanpa query/user-info, status HTTP dan durasi dengan format kotak.

Header, body request/response, token, password dan pesan error mentah tidak dicetak. Request yang mengandung query/fragment/user-info dilewati. Error logger bawaan package dinonaktifkan karena versi ini tetap mencetak body error meski responseBody=false; interceptor pendamping menampilkan metadata error saja dan meneruskan exception/respons asli ke ApiClient. Pesan backend tetap dapat dipakai UI. Tidak ada Dio/logger terpisah pada page/fitur.

- Sukses JSON `{data: ...}`, HTTP 204 → null. Response malformed menjadi INVALID_RESPONSE.
- Error `{error: {code, message, requestId}}`. Server message ditampilkan; fallback lokal hanya untuk kegagalan transport atau body tanpa pesan yang valid.
- Request default terautentikasi; health memakai `authenticated: false` sehingga tidak membaca credential device.
- Login memakai `/auth/login` publik. Startup tetap membuka Login setelah intro selesai. Saat Login dibuka, token lama dihapus dan refresh credential dikirim ke `/auth/logout` best effort. Selama aplikasi dipakai, ApiClient mengoordinasikan satu refresh untuk request resource yang mendapat 401 dan replay maksimal sekali. Logout/pergantian akun menolak rotasi lama. Logout manual memakai refresh credential agar tetap bisa mencabut sesi saat access kedaluwarsa.
- POST/PUT/PATCH/DELETE tidak di-retry otomatis saat timeout. Kunci operasi diberikan oleh use case sesuai intent; jangan mengganti key hanya karena respons belum diterima.
- Request/account generation mencegah hasil akun lama diterapkan setelah save/clear credential. Uji perubahan akun nyata dan storage native tetap diperlukan ketika auth selesai.
- ApiClient mendukung JSON, multipart foto dan byte foto privat; ketiganya mengikuti koordinasi refresh. PDF/XLSX dibuat lokal dari hasil laporan aktif.

## Batas native development/release

- Android min SDK minimal 24 mengikuti source plugin secure storage; INTERNET tersedia dan backup aplikasi nonaktif. Cleartext hanya pada manifest debug untuk backend lokal.
- iOS memakai InfoDebug.plist dengan pengecualian HTTP/local-network khusus Debug; Profile/Release memakai Info.plist tanpa pengecualian tersebut. Release juga ditolak resolver API bila URL bukan HTTPS.
- Keychain entitlements disiapkan untuk Debug/Profile/Release sesuai petunjuk plugin. Provisioning, persistensi/reinstall dan kemampuan device belum diverifikasi melalui build native.
- Application ID Android dan bundle ID iOS adalah `id.giapp.nivora`. Ikon Android dan iOS memakai aset NIVORA. Upload key lokal ada di `android/nivora-upload.jks` dengan konfigurasi `android/key.properties`; keduanya diabaikan Git dan wajib dicadangkan privat. Instalasi lama dengan ID contoh tidak dapat diperbarui langsung oleh ID baru.
- Firebase Android/iOS telah diregistrasi pada project `nivora-gia`. Base URL produksi dan URL legal/support publik masih perlu dipastikan; metode pembayaran langganan juga perlu ditinjau terhadap kebijakan Play. Jangan menyalin credential NALARA atau menaruh secret dalam dart-define/asset.

Panduan build dan gerbang publikasi ada di [persiapan Google Play](../docs/PLAY_RELEASE.md). Setelah URL backend HTTPS produksi tersedia, jalankan dari folder ini:

Untuk memilih kenaikan versi Major, Minor, atau Patch secara interaktif dan membuat AAB, gunakan [panduan release AAB](scripts/RELEASE_AAB.md) dan jalankan `./scripts/release_aab.sh`.

```sh
NIVORA_API_BASE_URL=https://domain-api-produksi.example ./scripts/build_play_aab.sh
```

Ganti domain contoh dengan domain produksi sungguhan. Skrip menolak domain contoh, IP lokal, Firebase package yang salah, dan AAB tanpa tanda tangan.

## Pemeriksaan

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
```

Source test dengan fake adapter/repository ada di `test/`. `flutter test` adalah langkah runtime tersendiri dan belum dijalankan dalam task ini. Tidak ada APK/AAB/IPA, simulator, device, server atau API nyata yang dijalankan sebagai bagian verifikasi foundation; hasil aktual ada di [VERIFICATION.md](../docs/VERIFICATION.md).

## Registrasi dan legal

Form menggunakan Bloc dan API `POST /auth/register`. Dokumen dibaca dari aset JSON yang disinkronkan dari folder root `legal/` dengan `python3 legal/scripts/sync.py`. Password minimal 12 karakter, persetujuan wajib, dan versi dokumen dikirim ke server. Tidak ada login otomatis setelah registrasi.

## Lupa password

Alur email → OTP → password baru ada di `/forgot-password`. Ketiga layar memakai aset `assets/Forgot password/1.png` sampai `3.png`, input bersama login, progres tiga tahap, dan cooldown kirim ulang dari `resendAfterSeconds` respons backend. Durasi diatur lewat `.env` backend, bukan konstanta Flutter. Backend membutuhkan MongoDB dan konfigurasi Resend sesuai `docs/AUTHENTICATION.md`.

## Firebase

Ikuti [panduan setup Firebase](../docs/FIREBASE_SETUP.md) untuk FCM dan Cloud Storage backend.

## Penjualan dan penarikan

Akses cepat Penjualan memilih toko dan batch aktif. Penarikan memprioritaskan H-1, Hari Ini dan Lewat. Form custom menggunakan Bloc dan API inspections. Tab Penerimaan memproses barang yang sudah dibawa pulang. Pengingat expiry dapat membuka pengecekan batch langsung. Jalankan setup index backend sebelum menyimpan pengecekan pertama.
