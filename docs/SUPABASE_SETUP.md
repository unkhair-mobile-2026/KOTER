# Tahap 4 — Setup Supabase untuk KOTER

## 1. Siapkan project
- Buat Supabase project milik Anda.
- Di SQL Editor, jalankan `supabase/migrations/202611200001_initial_schema.sql` dalam urutan migrasi.
- Pastikan tabel, tipe enum, trigger `create_profile_on_signup`, dan RLS muncul.

## 2. Jalankan Flutter
**Jangan menaruh service_role key di aplikasi Flutter.** Hanya project URL dan publishable/anon key yang boleh digunakan untuk koneksi client.

```bash
flutter create --platforms=android,ios,web .
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

`main.dart` kini menginisialisasi Supabase jika dua build defines tersedia. Jika tidak, aplikasi tetap membuka *preview* antarmuka tahap sebelumnya. Inisialisasi SDK **bukan** bukti autentikasi atau pembayaran sudah terintegrasi.

## 3. Aturan keamanan tahap ini
- Tabel bisnis diaktifkan RLS.
- Pengguna yang baru terdaftar mendapatkan role `customer` dari trigger database; metadata pendaftaran tidak dapat memilih `admin`.
- Organizer, event, pesanan, pembayaran, tiket, dan audit-log tidak dapat diubah langsung oleh aplikasi. Alur penulisan harus menggunakan backend tepercaya dengan validasi bisnis.
- Event berstatus `published` boleh dibaca publik, event draft dibaca hanya oleh pemilik atau admin.
- Migrasi **tidak** membuat akun admin otomatis. Penetapan admin harus dilakukan secara terkontrol oleh pengelola database.
- QR token asli jangan diletakkan dalam data publik atau dibuat dari nomor tiket sederhana.

## 4. Belum aktif
- Auth login/register dan middleware route berdasarkan sesi dan role.
- Panel create/edit organizer, verifikasi admin, flow pembayaran simulasi, pencadangan stok transaksi, penerbitan tiket, QR scanner, fungsi backend dan notifikasi realtime.
- Native Android/iOS belum dapat diuji di lingkungan ini (Flutter SDK tidak terpasang).

## 5. Pengujian wajib sebelum dipakai
1. Insert akun via Supabase Auth dan lihat role default `customer`.
2. Uji user A tidak bisa membaca order user B.
3. Uji metadata signup `role=admin` tidak meningkatkan role.
4. Uji user biasa tidak bisa menulis tabel `payments`, `tickets`, `events`.
5. Uji anon hanya bisa melihat event yang `published`.
6. Audit semua SECURITY DEFINER sebelum mengaktifkan layanan produksi.

Catatan: jangan jalankan migrasi ini di database yang sudah memiliki tabel serupa tanpa peninjauan dan backup.
