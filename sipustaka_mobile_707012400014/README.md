# sipustaka_mobile_707012400014 — Modul 13

Aplikasi Flutter hasil lanjutan Modul 12. Aplikasi memakai SQLite untuk cache offline dan token, membaca data cache lebih dahulu, lalu memperbarui dari Laravel ketika server tersedia. Operasi tulis memerlukan koneksi.

Atur IP di `lib/config/api_config.dart` (Android Emulator: `10.0.2.2`; HP: IP laptop). Jalankan API dengan `php artisan serve --host=0.0.0.0 --port=8000`, kemudian `flutter pub get` dan `flutter run`.
