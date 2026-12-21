# KOTER — revisi 1 (payment ditunda)
- Mode demo dan pemilihan role preview dilepas dari aplikasi.
- Checkout menyimpan pesanan pending melalui Supabase, tanpa penerbitan tiket palsu.
- Migrasi 005 menonaktifkan RPC pembayaran simulasi dan toggle admin. Data historis tidak dihapus.
- UI Customer, Organizer, Admin yang ada dipertahankan; belum diaudit seluruhnya.
- Biaya layanan belum diterapkan pada checkout; perlu sinkronisasi frontend dan database.

## Menjalankan
Gunakan Flutter SDK terbaru yang kompatibel. Jika folder platform belum lengkap, jalankan `flutter create --platforms=android,ios,web .`, kemudian `flutter pub get` dan `python tools/configure_native.py`. Salin env.example.json menjadi env.json dan isi URL serta publishable/anon key. Jangan gunakan service role. Pada database baru jalankan migrasi 001–005 berurutan. Pada database lama yang sudah memiliki 001–004, tinjau dan jalankan hanya 005 setelah backup. Jangan menjalankan migrasi lama ulang sembarangan.

`flutter analyze`, `flutter test`, `flutter run --dart-define-from-file=env.json`.

Belum diuji dengan Flutter SDK atau Supabase aktif. Bukan APK final. Pembayaran, penerbitan tiket berbayar, dan refund uang belum tersedia. Audit transaksi historis simulasi sebelum penggunaan produksi.
