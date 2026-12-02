# SweetCake — Frontend 🍰

Aplikasi Flutter (Dart) untuk **SweetCake**, aplikasi digital penjualan kue untuk UMKM.
Repo ini **hanya berisi frontend**. Backend (Express.js) ada di repo terpisah.

## Teknologi

| Bagian | Teknologi |
|---|---|
| Bahasa | Dart (Flutter 3.44 / Dart 3.12) |
| State management | Provider |
| HTTP | `http`, `http_parser` (upload multipart) |
| Penyimpanan lokal | `shared_preferences` (sesi login) |
| Gambar | `image_picker` |

## Struktur folder

```text
sweetcake_app/
├── lib/
│   ├── config/     api_config.dart, theme.dart
│   ├── models/     user, category, product, order, dashboard
│   ├── services/   api_client + service per fitur
│   ├── providers/  state management (Provider)
│   ├── screens/    14 halaman
│   ├── widgets/    komponen bersama
│   ├── utils/      formatters, validators
│   └── main.dart
├── assets/         fonts + images
├── test/           13 pengujian unit & widget
└── pubspec.yaml
```

## Menjalankan

Backend harus sudah berjalan di `http://localhost:5000`.

```bash
cd sweetcake_app
flutter pub get
flutter run -d chrome      # web
flutter run -d windows     # desktop
flutter run                # emulator / HP Android
```

Alamat API menyesuaikan platform otomatis (`lib/config/api_config.dart`):

| Platform | URL API |
|---|---|
| Web, Windows, iOS simulator | `http://localhost:5000/api` |
| Emulator Android | `http://10.0.2.2:5000/api` |
| HP fisik (satu jaringan Wi-Fi) | jalankan dengan `--dart-define` |

HP fisik:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000/api
```

## Pengujian

```bash
cd sweetcake_app
flutter test
```

13 pengujian: parsing model (angka dari JSON string), format rupiah/tanggal Indonesia,
validasi form, serta widget kartu produk dan chip status.

## Catatan build

`flutter analyze` bisa gagal (`analysis server exited with code 255`) bila path project
mengandung karakter non-ASCII — pakai `dart analyze lib`. Untuk build web di path seperti itu:

```bash
flutter build web --no-web-resources-cdn --no-tree-shake-icons
```

## Kredit

Foto produk contoh berasal dari Pexels dan dipakai sesuai lisensinya.