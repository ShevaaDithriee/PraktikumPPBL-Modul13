import 'package:flutter/material.dart';

import '../config/app_theme.dart';

// ============================================================
// FUNGSI BANTUAN
// ============================================================

/// Kunci global agar SnackBar bisa ditampilkan dari mana saja.
/// Dipasang di MaterialApp (lihat main.dart).
final messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Menampilkan pesan di bagian bawah layar.
/// Hijau untuk sukses, merah untuk error.
void showMessage(String text, {bool isError = false}) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.danger : AppColors.success,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
}

// ------------------------------------------------------------
// FILE SAMPUL
// ------------------------------------------------------------

/// Ekstensi sampul yang boleh diunggah (sama dengan validasi Laravel)
const allowedCoverExtensions = ['jpg', 'jpeg', 'png'];

/// Batas ukuran sampul: 2 MB
const maxCoverSize = 2 * 1024 * 1024;

/// Mengambil ekstensi file, contoh: "sampul.PNG" -> "png"
String fileExtension(String fileName) {
  if (!fileName.contains('.')) return '';
  return fileName.split('.').last.toLowerCase();
}

// ------------------------------------------------------------
// TANGGAL
// ------------------------------------------------------------

const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Mengubah DateTime menjadi teks, contoh: "14 Nov 2026"
String formatTanggal(DateTime? date) {
  if (date == null) return '-';
  return '${date.day} ${_bulan[date.month - 1]} ${date.year}';
}
