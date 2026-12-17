import '../services/local_db.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/book.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import 'book_state.dart';

// ============================================================
// BOOK CUBIT (CRUD BUKU)
// ============================================================
// Pola setiap fungsi selalu sama:
//   1. emit state "loading"
//   2. panggil API (di dalam try)
//   3. berhasil -> emit state dengan data baru
//      gagal     -> emit state dengan pesan error (catch)

class BookCubit extends Cubit<BookState> {
  final ApiService api;

  BookCubit(this.api) : super(const BookState());

  /// READ: ambil semua buku (GET /books)
  Future<void> loadBooks() async {
    final cached = await LocalDb.instance.readBooks();
    if (cached.isNotEmpty)
      emit(
        BookState(
          books: cached.map((r) => Book.fromMap(r)).toList(),
          isLoading: true,
        ),
      );
    else
      emit(BookState(books: state.books, isLoading: true));
    try {
      final items = await api.getBooks();
      await LocalDb.instance.cacheBooks(
        items.map((item) => item.toMap()).toList(),
      );
      emit(BookState(books: items));
    } on ApiException catch (e) {
      emit(BookState(books: state.books, errorText: e.message));
    }
  }

  /// READ: ambil satu buku terbaru (GET /books/{id})
  Future<void> loadBookDetail(int id) async {
    try {
      final book = await api.getBook(id);
      emit(BookState(books: _replaceBook(book)));
    } on ApiException catch (e) {
      emit(BookState(books: state.books, message: e.message, isError: true));
    }
  }

  /// CREATE: tambah buku (POST /books). Mengembalikan true jika berhasil.
  /// [cover] boleh null jika tidak ada sampul.
  Future<bool> createBook({
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
  }) async {
    emit(BookState(books: state.books, isSaving: true));
    try {
      final newBook = await api.createBook(
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
      );
      emit(
        BookState(
          books: [newBook, ...state.books], // taruh paling atas
          message: 'Buku berhasil ditambahkan 📚',
        ),
      );
      await LocalDb.instance.cacheBooks(
        state.books.map((item) => item.toMap()).toList(),
      );
      return true;
    } on ApiException catch (e) {
      // Contoh: 422 jika data tidak valid
      emit(BookState(books: state.books, message: e.message, isError: true));
      return false;
    }
  }

  /// UPDATE: ubah buku (PATCH /books/{id}). Mengembalikan true jika berhasil.
  /// [cover] = sampul pengganti (null = sampul lama tetap dipakai).
  Future<bool> updateBook(
    int id, {
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
  }) async {
    emit(BookState(books: state.books, isSaving: true));
    try {
      final updated = await api.updateBook(
        id,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahunTerbit,
        stok: stok,
        cover: cover,
      );
      emit(
        BookState(
          books: _replaceBook(updated),
          message: 'Buku berhasil diubah ✏️',
        ),
      );
      await LocalDb.instance.cacheBooks(
        state.books.map((item) => item.toMap()).toList(),
      );
      return true;
    } on ApiException catch (e) {
      emit(BookState(books: state.books, message: e.message, isError: true));
      return false;
    }
  }

  /// DELETE: hapus buku (DELETE /books/{id}). Mengembalikan true jika berhasil.
  Future<bool> deleteBook(int id) async {
    emit(BookState(books: state.books, isSaving: true));
    try {
      await api.deleteBook(id);
      emit(
        BookState(
          books: state.books.where((b) => b.id != id).toList(),
          message: 'Buku berhasil dihapus 🗑️',
        ),
      );
      await LocalDb.instance.cacheBooks(
        state.books.map((item) => item.toMap()).toList(),
      );
      return true;
    } on ApiException catch (e) {
      // Contoh: 409 jika buku masih dipinjam
      emit(BookState(books: state.books, message: e.message, isError: true));
      return false;
    }
  }

  /// Mengganti satu buku di dalam daftar dengan versi terbarunya.
  List<Book> _replaceBook(Book newBook) {
    return state.books.map((b) => b.id == newBook.id ? newBook : b).toList();
  }
}
