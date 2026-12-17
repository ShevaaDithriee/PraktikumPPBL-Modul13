import 'package:flutter_test/flutter_test.dart';
import 'package:sipustaka_mobile_nim/models/book.dart';
import 'package:sipustaka_mobile_nim/models/loan.dart';
import 'package:sipustaka_mobile_nim/models/user.dart';

// Tes sederhana untuk memastikan factory fromJson() bekerja.
void main() {
  test('User.fromJson', () {
    final user = User.fromJson({'id': 1, 'name': 'Budi', 'email': 'b@mail.com'});
    expect(user.name, 'Budi');
  });

  test('Book.fromJson membaca sampul yang boleh null', () {
    final book = Book.fromJson({
      'id': 1,
      'judul': 'Laravel untuk Pemula',
      'penulis': 'Budi',
      'penerbit': 'Informatika',
      'tahun_terbit': '2024',
      'stok': 3,
      'cover_url': null,
    });
    expect(book.tahunTerbit, 2024);
    expect(book.hasCover, false);
    expect(book.isAvailable, true);
  });

  test('Book dengan stok 0 tidak tersedia', () {
    final book = Book.fromJson({
      'id': 2,
      'judul': 'X',
      'penulis': 'Y',
      'penerbit': 'Z',
      'tahun_terbit': 2020,
      'stok': 0,
      'cover_url': 'http://192.168.1.15:8000/api/books/2/cover',
    });
    expect(book.isAvailable, false);
    expect(book.hasCover, true);
  });

  test('Loan.fromJson membaca status dan relasi book', () {
    final loan = Loan.fromJson({
      'id': 5,
      'book_id': 2,
      'user_id': 7,
      'tanggal_pinjam': '2026-11-14',
      'tanggal_kembali': null,
      'status': 'Dipinjam',
      'book': {'id': 2, 'judul': 'Belajar Flutter'},
    });
    expect(loan.isReturned, false);
    expect(loan.bookTitle, 'Belajar Flutter');
    expect(loan.tanggalPinjam?.year, 2026);
    expect(loan.tanggalKembali, isNull);

    final done = Loan.fromJson({
      'id': 6,
      'book_id': 2,
      'user_id': 7,
      'status': 'Dikembalikan',
    });
    expect(done.isReturned, true);
  });
}
