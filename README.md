# TokoKita

Aplikasi toko online multi-role berbasis Flutter untuk **pembeli**, **kasir**, dan **admin**. Tersedia untuk Android/iOS maupun web (Flutter Web), dengan pembayaran melalui Midtrans.

## Fitur

| Role   | Fitur utama                                                                 |
| ------ | --------------------------------------------------------------------------- |
| Pembeli | Katalog produk, pencarian, detail produk, keranjang, checkout, pembayaran Midtrans, riwayat pesanan, dan struk |
| Kasir   | Dashboard, kelola produk (tambah/edit/hapus), dan riwayat transaksi         |
| Admin   | Dashboard penjualan, kelola akun staff, dan laporan transaksi               |

### Refresh data tanpa restart

Dashboard kasir dan admin memuat ulang data dari server secara otomatis:

- setiap 15 detik selama halaman sedang terbuka,
- saat aplikasi kembali aktif dari background,
- lewat tombol refresh di header atau tarik-ke-bawah (pull to refresh),
- tombol refresh juga tersedia di halaman riwayat transaksi.

Data lama tetap dipertahankan bila refresh otomatis gagal karena masalah jaringan.

## Teknologi

- Flutter 3.x / Dart 3.x
- `http` untuk komunikasi API
- `shared_preferences` untuk sesi login
- `image_picker` untuk foto produk
- `webview_flutter` (mobile) dan `url_launcher` (web) untuk pembayaran Midtrans

## Struktur proyek

```
lib/
├── config/        # tema, transisi, konfigurasi API
├── models/        # model data
├── screens/       # halaman per role (admin, auth, kasir, user)
├── services/      # akses API
├── utils/         # formatter
├── widgets/       # komponen UI yang dipakai ulang
└── main.dart
assets/fonts/      # font Poppins
docs/              # dokumen desain UI/UX
scripts/           # skrip build untuk Vercel
web/               # aset & konfigurasi Flutter Web
```

## Prasyarat

- Flutter SDK `stable` (Dart `>= 3.12.2`)
- Backend TokoKita yang mengekspos endpoint `/api/...`
- Chrome (untuk menjalankan versi web)

## Menjalankan lokal

```bash
flutter pub get
flutter run -d chrome
```

Secara default aplikasi terhubung ke backend produksi
`https://toko-kita-be.vercel.app`. Untuk memakai backend lokal, jalankan:

```bash
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000
```

## Build web

```bash
flutter build web --release --dart-define=API_BASE_URL=https://api.contoh.com
```

Hasil build ada di `build/web`.

## Deploy ke GitHub

```bash
git init
git add .
git commit -m "chore: siapkan proyek untuk deploy"
git branch -M main
git remote add origin https://github.com/<username>/<repo>.git
git push -u origin main
```

Folder `build/`, `.dart_tool/`, `.idea/`, dan `.env` sudah dikecualikan lewat `.gitignore`.

## Deploy ke Vercel

1. Import repository GitHub di [vercel.com/new](https://vercel.com/new).
2. Tambahkan Environment Variable:
   - **Key:** `API_BASE_URL`
   - **Value:** `https://toko-kita-be.vercel.app`
3. Klik **Deploy**.

Konfigurasi build sudah otomatis melalui `vercel.json` dan `scripts/vercel-build.sh`:
skrip tersebut mengunduh Flutter SDK, menjalankan `flutter pub get`, lalu
`flutter build web --release` dengan `API_BASE_URL` dari environment Vercel.

Pastikan backend mengizinkan **CORS** dari domain Vercel (misalnya
`https://tokokita.vercel.app`), karena aplikasi web memanggil API langsung dari
browser.

Butuh Flutter versi tertentu? Set Environment Variable `FLUTTER_VERSION`
(misal `3.35.0`); default-nya `stable`.

> Pembayaran Midtrans di web dibuka pada tab baru, lalu status pembayaran dipantau
> otomatis oleh aplikasi. Di Android/iOS pembayaran tetap memakai WebView.

## Testing

```bash
flutter analyze
flutter test
```

## Lisensi

Proyek privat. Seluruh hak cipta milik pemilik TokoKita.
