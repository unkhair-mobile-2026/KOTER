# KOTER — Informasi dan Pemesanan Tiket Konser di Kota Ternate

Aplikasi mobile KOTER dikembangkan menggunakan **Flutter dan Dart**. Repository ini berisi source code aplikasi Flutter, aset antarmuka, serta dokumentasi kelompok.

## Identitas Kelompok

- **Nama kelompok:** KOTER
- **Nama aplikasi:** KOTER
- **Teknologi:** Flutter (Dart)
- **Backend/database:** Supabase (sesuaikan dengan implementasi yang sudah dibuat)

## Anggota Kelompok

| No. | Nama | NPM | Role |
|---:|---|---|---|
| 1 | Muh Jasmin | 07352411172 | Belum diisi |
| 2 | Ensi Pratama | 0735241111 | Belum diisi |
| 3 | Cheysi A Dengo | 07352411187 | Belum diisi |
| 4 | Sri Meliyana | 07352411034 | Belum diisi |

> Lengkapi kolom role sesuai pembagian tugas kelompok sebelum dikumpulkan.

## Struktur Project

```text
KOTER/
├── assets/images/concert_bg.png
├── docs/ui-reference.png
├── lib/
│   ├── core/constants/
│   ├── core/theme/
│   ├── screens/
│   └── widgets/
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

## Dokumentasi Project Akhir

- **Laporan (Google Docs):** GANTI_DENGAN_LINK_GOOGLE_DOCS
- **Presentasi (Google Slides):** GANTI_DENGAN_LINK_GOOGLE_SLIDES

Pastikan akses tautan diatur agar dosen dapat membukanya.

## Menjalankan Aplikasi

Pastikan Flutter SDK sudah terpasang dan perangkat/emulator tersedia.

```bash
flutter doctor
flutter pub get
flutter run
```

Jika folder konfigurasi platform belum tersedia, buat dari direktori project dengan perintah:

```bash
flutter create . --platforms=android,ios,web
```

## Catatan

- Source code Flutter ditempatkan langsung pada root repository, bukan di dalam subfolder `flutter_koter`.
- Folder hasil build seperti `build/` dan `.dart_tool/` tidak perlu diunggah ke GitHub.
- `docs/ui-reference.png` merupakan referensi tampilan awal dari berkas project yang diberikan.
