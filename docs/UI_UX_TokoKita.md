# TokoKita — UI/UX Design System & Spec

> Status implementasi: **seluruh layar utama sudah memakai design system ini** —
> Landing, Auth (pembeli/staff/daftar), Beranda, Detail, Keranjang, Struk, Profil,
> Dashboard Kasir, Kelola Produk (termasuk form tambah/edit), Riwayat Transaksi,
> Dashboard Admin, dan Kelola Akun Staff (termasuk form tambah akun).

---

## 1. Prinsip Desain

| Prinsip | Penerapan |
| --- | --- |
| **Satu aksi utama per layar** | Checkout, Simpan, Login selalu tombol solid hijau penuh lebar. |
| **Hierarki lewat ukuran & warna** | Judul dark green 18–28, isi 12–14 grey, harga hijau bold. |
| **Konsisten** | Semua radius & shadow dari token, bukan angka lepas. |
| **Ramah jempol** | Target sentuh ≥ 44px, aksi utama di bawah (bottom bar / FAB). |
| **Cepat dipahami** | Empty state selalu memberi aksi lanjutan (Muat Ulang / Belanja). |
| **Jujur pada data** | Status transaksi punya chip warna yang seragam di semua layar. |

---

## 2. Design Tokens

### Warna
| Token | Hex | Penggunaan |
| --- | --- | --- |
| `AppColors.primary` | `#35A853` | Tombol utama, harga, ikon terpilih |
| `AppColors.primaryDark` | `#187A3A` | Judul, gradient akhir, teks di hijau pudar |
| `AppColors.primarySoft` | `#E8F5EC` | Latar ikon bulat, badge lembut |
| `AppColors.background` | `#F5F7F5` | Latar halaman |
| `AppColors.surface` | `#FFFFFF` | Kartu, form, app bar |
| `AppColors.border` | `#E6EBE6` | Garis input & divider |
| `AppColors.textPrimary` | `#1C2A20` | Judul & teks utama |
| `AppColors.textSecondary` | `#6B7A6F` | Teks isi |
| `AppColors.textMuted` | `#9AA79D` | Caption, placeholder |
| `AppColors.warning` | `#F5A524` | Pil promo, status menunggu |
| `AppColors.danger` | `#E5484D` | Hapus, logout, stok habis |
| `AppColors.dangerSoft` | `#FDECEC` | Latar tombol logout |
| `AppColors.info` | `#3B82F6` | Status dikirim |
| Gradient utama | `#35A853 → #187A3A` | Header dashboard, banner promo |

### Radius
- Card / sheet image: **16**
- Tombol & input: **14**
- Bottom sheet: **24**
- Pil / chip: **999**

### Shadow
```dart
// shadow standar kartu (5% black)
BoxShadow(color: Color(0x0D000000), blurRadius: 16, offset: Offset(0, 4))

// shadow mengambang (kartu ringkasan, header)
BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 8))
```
> Kartu memakai shadow tipis, **bukan** elevasi Material yang tebal.

### Spacing
`4 / 8 / 12 / 16 / 20 / 24 / 32` — padding halaman **16**, jarak antar kartu **12**, antar seksi **20–24**.

### Tipografi (Poppins)
| Style | Size | Weight | Pemakaian |
| --- | --- | --- | --- |
| displaySmall | 28 | Bold 700 | Judul landing / angka besar |
| headlineSmall | 24 | Bold 700 | Judul halaman auth |
| titleLarge | 18 | Bold 700 | Judul app bar |
| titleMedium | 16 | SemiBold 600 | Judul seksi |
| titleSmall | 14 | SemiBold 600 | Nama produk, label kartu |
| bodyLarge | 14 | Regular 400 | Teks isi |
| bodyMedium | 13 | Regular 400 | Deskripsi |
| bodySmall | 12 | Regular 400 | Caption, tanggal |
| labelLarge | 14 | SemiBold 600 | Teks tombol |

---

## 3. Komponen Reusable

| Komponen | File | Catatan |
| --- | --- | --- |
| Design system | `lib/config/theme.dart` | Warna, tipografi, theme tombol/input/kartu |
| Transisi halaman | `lib/config/app_transitions.dart` | `FadePageRoute`, `SlideUpPageRoute`, `SharedAxisPageRoute` |
| Kartu produk | `lib/widgets/product_card.dart` | Gambar menutupi lebar, badge "Stok Habis", tombol keranjang bulat |
| Kartu transaksi | `lib/widgets/transaction_card.dart` | Expand untuk detail, chip status otomatis |
| Chip status | `lib/widgets/status_chip.dart` | `StatusChip.fromStatus()` memetakan status backend |
| Judul seksi | `lib/widgets/section_header.dart` | Judul + aksi "Lihat Semua / Reset" |
| Empty state | `lib/widgets/empty_state.dart` | Ikon bulat + penjelasan + aksi |
| Format uang/tanggal | `lib/utils/formatters.dart` | `rupiah`, `rupiahRingkas`, `tanggalPanjang`, `tanggalJam` |

**Aturan tombol**
1. Hanya **satu** tombol solid hijau per layar (aksi utama).
2. Aksi sekunder = OutlinedButton atau TextButton.
3. Aksi destruktif = teks/latar merah soft, tidak pernah hijau.
4. Tombol penuh lebar (`double.infinity`) untuk alur checkout/login/simpan.

---

## 4. Wireframe

### 4.1 Beranda Pembeli
```
┌───────────────────────────────────┐
│ ( ) TokoKita              ( bell )│  appbar transparan
│                                   │
│ ╭───────────────────────────────╮ │
│ │ Belanja Hemat    (basket)     │ │  gradient hijau, radius 16
│ │ di TokoKita!                  │ │
│ │ Murah • Lengkap • Terpercaya  │ │
│ │ [ Belanja Sekarang ]          │ │  pil amber → scroll ke produk
│ ╰───────────────────────────────╯ │
│                                   │
│ Kategori                   Reset  │
│  (o)   (o)    (o)    (o)   (o)    │  ikon bulat 52px, label 11
│ Semua Sembako Minuman Snack ...   │
│                                   │
│ Produk Pilihan          8 produk  │
│ ╭──────────╮  ╭──────────╮        │
│ │  gambar  │  │  gambar  │        │  grid 2 kolom, rasio 0.66
│ │          │  │          │        │
│ ├──────────┤  ├──────────┤        │
│ │ Nama     │  │ Nama     │        │
│ │ Rp 12.500(+)(keranjang)         │
│ ╰──────────╯  ╰──────────╯        │
│                                   │
│ [Beranda] [Keranjang•2] [Profil]  │  badge jumlah item
└───────────────────────────────────┘
```

### 4.2 Detail Produk
```
┌───────────────────────────────────┐
│ <                                 │
│ ┌───────────────────────────────┐ │
│ │        GAMBAR PRODUK          │ │  area putih 300px
│ └───────────────────────────────┘ │
│ Nama Produk              [Stok 8] │  badge hijau / merah
│ Rp 12.500                         │
│ ───────────────────────────────   │
│ Deskripsi Produk                  │
│ teks isi ...                      │
│                                   │
│ ╭ sticky bottom ╮ [ + Tambah ]    │  satu-satunya aksi solid
└───────────────────────────────────┘
```

### 4.3 Keranjang & Checkout
```
┌───────────────────────────────────┐
│ Keranjang              (hapus)    │
│ Produk (3 item)      Kosongkan    │
│ ╭───────────────────────────────╮ │
│ │ [img] Nama        (x)         │ │
│ │       Rp 12.500  [+ 2 -]      │ │
│ ╰───────────────────────────────╯ │
│ ╭───────────────────────────────╮ │
│ │ (truk) Informasi Pengiriman   │ │
│ │ Nama Penerima                 │ │
│ │ Email (untuk struk)           │ │
│ │ Alamat Lengkap                │ │
│ ╰───────────────────────────────╯ │
│ ┌ sticky bottom ─────────────────┐│
│ │ Total Pembayaran     3 item    ││
│ │ Rp 37.500                      ││
│ │ [ Bayar / Checkout ]           ││
│ └────────────────────────────────┘│
└───────────────────────────────────┘
```

### 4.4 Dashboard Kasir
```
┌───────────────────────────────────┐
│ ╭──────── gradient ─────────────╮ │
│ │ (badge) Halo, kasir1    (out) │ │
│ │         Selasa, 1 Des 2026    │ │
│ │ ╭───────────────────────────╮ │ │  kartu ringkasan putih
│ │ │ 12 Transaksi │ Rp 1,2 jt   │ │ │
│ │ ╰───────────────────────────╯ │ │
│ ╰───────────────────────────────╯ │  sudut bawah 28
│ Menu Cepat                        │
│ ╭─────────────╮ ╭─────────────╮   │
│ │ Kelola      │ │ Riwayat     │   │
│ │ Produk   →  │ │ Transaksi → │   │
│ ╰─────────────╯ ╰─────────────╯   │
│ Pesanan Masuk         Lihat Semua │
│ ╭───────────────────────────────╮ │
│ │ (nota) Pesanan #1024  Selesai │ │
│ │        Budi • Rp 37.500   v   │ │  tap → detail
│ ╰───────────────────────────────╯ │
└───────────────────────────────────┘
```

### 4.5 Admin
- Struktur visual sama dengan Dashboard Kasir.
- Ganti kartu ringkasan menjadi **Total Pendapatan** + **Total Transaksi**.
- Tambah kartu grafik: batang 7 hari, tinggi batang `primary` dengan track `primarySoft`,
  label hari `bodySmall`, nilai di atas batang `titleSmall`.
- Menu: **Kelola Akun Staff** (satu kartu list, tanpa FAB ganda).

---

## 5. Alur UX

```
Pembeli
Landing ──"Login Pembeli"──> Login ──> Beranda ──> Detail ──> Keranjang ──> Struk
   │                                     ▲            (tambah)
   └──"Login Staff"──> Login Staff ──┐   └──── Profil ──> Landing (logout)
                                     │
Kasir   <── role kasir ──────────────┤──> Dashboard ──> Kelola Produk ──> Form
Admin   <── role admin ──────────────┘                 └─> Riwayat Transaksi
```

**Aturan alur**
1. Guest boleh melihat Beranda, tapi **wajib login** saat Checkout (buka Login dengan
   pesan "Masuk dulu untuk menyelesaikan pesanan").
2. Setelah checkout sukses: keranjang dikosongkan, masuk Struk (tidak bisa back ke keranjang).
3. Logout selalu konfirmasi dialog agar tidak tertekan tak sengaja.
4. Staff yang salah role mendapat pesan jelas ("Akun ini bukan Kasir"), tetap di halaman login.
5. Setiap pull-to-refresh mempertahankan posisi tampilan (RefreshIndicator di atas scroll).

---

## 6. Rekomendasi Animasi & Transisi

| Momen | Transisi | Durasi | Kurva |
| --- | --- | --- | --- |
| Login → Home / Dashboard | Fade + scale 0.985 → 1 | 260 ms | `easeOutCubic` |
| Beranda → Detail Produk | Fade (`FadePageRoute`) | 260 ms | `easeOutCubic` |
| Keranjang → Struk (checkout) | Slide up 12% + fade (`SlideUpPageRoute`) | 320 ms | `easeOutCubic` |
| Dashboard → Kelola / Riwayat | Slide horizontal 8% + fade (`SharedAxisPageRoute`) | 300 ms | `easeOutCubic` |
| Ganti tab bawah | Tanpa animasi (IndexedStack), posisi scroll dipertahankan | — | — |
| Pilih kategori | `AnimatedContainer` 200 ms | 200 ms | `easeOut` |
| Buka detail transaksi | `AnimatedSize` + rotasi chevron | 220–240 ms | `easeOutCubic` |
| Snackbar | Slide + fade bawaan, durasi 1.4–2 s | — | — |

**Hindari**: transisi > 400 ms, animasi bounce untuk konten data, animasi paralel pada
lebih dari satu elemen besar.

---

## 7. Aksesibilitas & Kualitas

- Kontras teks utama di background: > 7:1; teks muted hanya untuk caption.
- Harga selalu ikut format `Rp 12.500` (pemisah ribuan titik).
- Status tidak hanya warna: chip punya **teks** status.
- Gambar produk punya placeholder & `errorBuilder` (tidak ada kotak rusak).
- Tombol nonaktif (stok habis / form kosong) berwarna abu, bukan hijau transparan.
- Semua aksi yang menghapus data memakai konfirmasi.

---

## 8. Catatan Implementasi

1. Font Poppins dibundel di `assets/fonts/` dan didaftarkan di `pubspec.yaml`
   (tidak butuh koneksi internet saat run).
2. `CartState` kini punya `changeQty()` sehingga tidak ada lagi pemanggilan
   `notifyListeners()` dari luar class, plus batas qty mengikuti stok.
3. Badge jumlah item muncul di tab Keranjang.
4. Dashboard Kasir menghitung **transaksi hari ini** dari field tanggal bila tersedia;
   jika backend belum mengirim tanggal, semua transaksi dihitung (aman untuk data lama).
5. `TransactionCard` toleran terhadap perbedaan nama field backend
   (`namaProduk`/`nama_produk`, `createdAt`/`created_at`/`tanggal`).
6. Mockup gambar tidak dapat digenerate (kredensial image model tidak valid di environment ini),
   sehingga visual acuan disajikan sebagai wireframe + kode Flutter yang bisa langsung dijalankan.
7. Halaman Auth memakai `AuthShell` (`lib/widgets/auth_shell.dart`): logo bulat, judul,
   kartu form, dan tombol utama penuh lebar. Login pembeli memvalidasi role `pembeli`;
   login staff hanya menerima `kasir`/`admin`. Password punya tombol lihat/sembunyikan.
8. Checkout mewajibkan login. Bila token belum ada, Keranjang membuka Login Pembeli
   dengan mode "kembali setelah login", lalu melanjutkan checkout tanpa kehilangan isi
   keranjang. Nama penerima otomatis terisi dari username.
9. Form produk (`tambah_produk_screen`, `edit_produk_screen`) memakai
   `ProductImagePicker` + `FormSaveBar` sticky. Input harga/stok dibersihkan dari
   titik/koma sebelum dikirim, dan divalidasi (`harga > 0`, `stok >= 0`).
10. Form tambah akun staff memakai pemilih role berbentuk kartu (Kasir/Admin) dengan
    penjelasan hak akses, bukan dropdown biasa.
11. Dashboard Admin memakai data `getAllTransaksi` (bukan angka dummy): total pendapatan,
    total transaksi, grafik batang 7 hari, dan daftar transaksi terbaru. Bila data belum
    punya tanggal, grafik menampilkan pesan informatif alih-alih batang kosong.
12. `FormSectionLabel`, `FormTips`, dan `FormSaveBar` diekstrak ke
    `lib/widgets/form_widgets.dart` agar semua form konsisten.
13. File duplikat/tanpa autentikasi dihapus: `detail_screen.dart`, `login_kasir_screen.dart`,
    `login_admin_screens.dart`, `success_screen.dart`, `splash_welcome_screen.dart`, dan
    `upload_service.dart` (tidak direferensikan layar mana pun).
14. Smoke test `test/ui_smoke_test.dart` merender 16 layar pada ukuran 390×844 untuk
    mendeteksi overflow/exception regresi (termasuk detail, keranjang berisi, dan struk).
15. Struk pembelian memakai banner sukses hijau, kartu struk dengan rincian item dan
    total yang menonjol, serta tombol "Kembali ke Beranda". Tombol back Android
    diarahkan ke Beranda (tidak kembali ke keranjang yang sudah dikosongkan).
16. Semua transisi logout/login memakai `FadePageRoute` agar perilaku animasi konsisten.
17. Endpoint **tidak diganti**: `ApiConfig.baseUrl` tetap
    `https://4g0hf82g-3000.asse.devtunnels.ms`, dengan rute
    `/api/auth/login` dan `/api/auth/register` sesuai server di `server/src/index.ts`.
18. Jika Dev Tunnel masih privat, permintaan akan kena `401 WWW-Authenticate: tunnel`
    atau redirect ke login GitHub sebelum sampai ke Express. `ApiService` kini
    mendeteksi hal itu dan menampilkan pesan "Dev Tunnel masih butuh autentikasi/akses
    anonymous", bukan "Username atau password salah". Perbaikan di sisi tunnel:
    jalankan di mesin yang mem-host tunnel:
    ```powershell
    devtunnel access create 4g0hf82g --anonymous
    # atau hanya port 3000:
    devtunnel access create 4g0hf82g --port 3000 --anonymous
    ```
    Alternatif tanpa anonymous: beri `X-Tunnel-Authorization: tunnel <TOKEN>` dari
    `devtunnel token 4g0hf82g --scopes connect`.
