/// Batas ukuran foto default yang dipakai validasi lokal dan teks UI.
/// Server mengontrol batas sebenarnya lewat MEDIA_MAX_SIZE_MB (default 5);
/// halaman profil usaha memakai nilai dari API bila tersedia.
const kDefaultMaxMediaMb = 5;

int maxMediaBytes(int mb) => mb * 1024 * 1024;
