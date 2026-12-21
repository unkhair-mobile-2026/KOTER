# KELOMPOK 2 - KOTER
#NAMA NAMA KELOMPOK 
1. Muh Jasmin (07352411172 Role : Project Coordinator / System Analyst
2. Ensi Pratama (07352411111) Role : Backend & Data Base Developer
3. Cheysi A Dengo (07352411187) Role : Mobile Frontend Developer
4. Sri Meliyana (07352411034) Role : UI/UX Designers










# KOTER — Konser Ternate

Aplikasi Flutter/Dart untuk event, pembelian tiket konser, dan pengelolaan event di Kota Ternate.

> **Status:** implementasi pengembangan terintegrasi untuk 3 role. **Belum dinyatakan production-ready**: perlu membuat native scaffolding Android/iOS, mengonfigurasi Supabase, memasang SDK Flutter, menjalankan migrasi, menguji build, keamanan, dan perangkat fisik. Transaksi pembayaran saat ini **simulasi** saja.

## Teknologi

Flutter · Dart · Riverpod · GoRouter · Supabase Auth · PostgreSQL RLS · Supabase Storage · QR Flutter · Mobile Scanner · Image Picker.

## Persiapan

- Flutter stable terbaru yang kompatibel dengan Dart SDK `>=3.4.0 <4.0.0`
- Android SDK + Android Studio (Android); Xcode + CocoaPods di macOS (iOS)
- Project Supabase baru

## Instalasi

1. Ekstrak ZIP ini dan buka direktori `KOTER` di VS Code.
2. Jalankan `flutter create --platforms=android,ios,web .` **di direktori KOTER** untuk membuat project native sesungguhnya (direktori platform dalam ZIP hanya berisi catatan bootstrap).
3. Jalankan `flutter pub get`.
4. Jalankan seluruh file SQL di `supabase/migrations/` sesuai urutan nama melalui **Supabase SQL Editor** pada project baru. Migration ini tidak dirancang untuk dipasang ulang pada database yang sudah berisi skema KOTER.
5. Di Supabase → Authentication → Providers → Email, aktifkan email/password, dan tentukan apakah konfirmasi email diwajibkan.
6. Salin `env.example.json` menjadi `env.json`, isi dengan **Project URL** dan **anon/publishable key**. Jangan gunakan `service_role` secret di aplikasi.
7. Jalankan `python tools/configure_native.py` setelah `flutter create` untuk menambahkan izin kamera.
8. Jalankan `flutter analyze`, `flutter test`, kemudian `flutter run --dart-define-from-file=env.json`.

```bash
cd KOTER
flutter create --platforms=android,ios,web .
flutter pub get
python tools/configure_native.py
flutter analyze
flutter test
flutter run --dart-define-from-file=env.json
```

Konfigurasi publik (URL + anon key) dipasok dari dart-defines. **RLS dan backend adalah batas keamanan sesungguhnya**; kredensial `service_role` tidak boleh masuk aplikasi.

## Menyiapkan admin pertama

Daftarkan 1 akun Customer melalui aplikasi. Setelah email terverifikasi, cari UUID pengguna dari Supabase → Authentication → Users. Lalu melalui **SQL Editor dengan akses pemilik project**:

```sql
update public.profiles
set role='admin'
where id='REPLACE_WITH_VERIFIED_ADMIN_USER_UUID';
```

Logout/login kembali agar dashboard Admin tampil. Jangan membuat pemilihan admin di aplikasi publik.

## Pengujian alur lengkap

1. **Customer:** registrasi, login, edit profil, ajukan menjadi organizer.
2. **Admin:** verifikasi pengajuan organizer melalui Approval.
3. **Organizer:** logout/login untuk memperbarui role; buat event, tambahkan jenis tiket dan kuota, ajukan event ke admin.
4. **Admin:** setujui event dari Approval.
5. **Customer:** buka event published, pilih tiket, buat order, bayar simulasi, buka QR tiket.
6. **Organizer:** pindai QR melalui kamera (atau masukkan token) untuk check-in. Coba ulangi untuk memastikan duplikasi ditolak.
7. **Customer:** lihat riwayat, batalkan order yang belum dibayar atau ajukan permintaan refund terhadap order dibayar.
8. **Admin:** tinjau refund dan pengaduan, lihat log, atur akun dan kategori.

Tidak ada event publik otomatis setelah migrasi. Event harus dibuat oleh Organizer dan disetujui Admin.

## Fitur yang dikembangkan

| Role | Fitur |
| --- | --- |
| Customer | Signup/login, dashboard & explore, detail event, favorit, checkout simulasi, QR tiket, riwayat, pengajuan refund, notifikasi, profil, pengajuan organizer |
| Organizer | Dashboard statistik, draft event, unggah poster, kategori tiket & kapasitas, pengajuan publikasi, laporan pendapatan per jenis tiket, check-in QR via kamera/token |
| Admin | Dashboard global, approval organizer dan event, aktivasi/nonaktivasi akun, transaksi, refund review, laporan pengaduan, kategori, biaya layanan tersimpan, audit log, sakelar mode simulasi |

## Batasan yang perlu diketahui

- **Belum ada payment gateway nyata.** Fungsi `simulate_ticket_payment()` tersedia hanya untuk pengujian, dan harus dinonaktifkan serta dicabut hak EXECUTE-nya sebelum produksi.
- **Refund** merupakan pengajuan/peninjauan administratif, **bukan pengembalian uang otomatis**, dan persetujuan tidak mengubah status pembayaran maupun tiket.
- **Biaya layanan** bisa disimpan Admin tetapi **belum masuk ke rumus checkout** pada versi pengembangan ini.
- Tiket dibatasi 10 per pesanan, masa reservasi 15 menit, dan check-in dilakukan melalui operasi database atomic.
- Event detail menampilkan poster unggahan Organizer; fallback menggunakan foto konser yang disediakan. Foto contoh tidak merepresentasikan event yang benar-benar diumumkan.
- Demo belum mempunyai push notification, pengaturan banner visual, sistem tim organizer, ekspor laporan, ataupun webhook payment gateway produksi.
- Kode **belum berhasil dikompilasi atau diuji pada Flutter SDK** di lingkungan penyusunan. Lakukan validasi dan perbaikan jika `flutter analyze` melaporkan masalah.

## Struktur direktori

```text
KOTER/
├── android/                       # platform native: generate via flutter create
├── ios/                           # platform native: generate via flutter create
├── web/                           # platform native: generate via flutter create
├── assets/images/                 # 8 foto konser milik user
├── docs/                          # arsitektur dan checklist
├── lib/
│   ├── main.dart
│   ├── app/                      # theme dan app shell
│   ├── core/services/            # Supabase & API
│   ├── features/
│   │   ├── authentication/
│   │   ├── customer/
│   │   ├── organizer/
│   │   ├── admin/
│   │   ├── events/
│   │   ├── tickets/
│   │   ├── transactions/
│   │   └── notifications/
│   └── shared/widgets/
├── supabase/migrations/           # SQL schema, RLS, workflow, admin
├── tools/                         # native setup and project checks
├── test/
├── pubspec.yaml
├── env.example.json
└── README.md
```

## Troubleshooting

- **Blank config screen:** isi `env.json` dan gunakan `--dart-define-from-file=env.json`.
- **No profile row:** migrasi 001 harus diterapkan sebelum signup; akun yang dibuat sebelum trigger harus di-backfill oleh admin.
- **Permission denied:** cek apakah akun mempunyai role tepat dan organizer sudah verified; RLS dijalankan server-side.
- **No published events:** buat event sebagai Organizer, tambah jenis tiket, ajukan ke Admin dan setujui.
- **Camera permission denied:** jalankan skrip konfigurasi native dan beri izin kamera pada perangkat.
- **Simulator iOS:** memerlukan Mac dengan Xcode; periksa dukungan kamera scanner pada simulator.

Lihat `docs/SECURITY_AND_TESTING.md` untuk pengujian keamanan dan peluncuran.
