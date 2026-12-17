import '../services/local_db.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/loan.dart';
import '../services/api_service.dart';
import 'loan_state.dart';

// ============================================================
// LOAN CUBIT (PEMINJAMAN)
// ============================================================
// Pola yang sama dengan BookCubit:
//   loading -> try (panggil API) -> emit data / catch -> emit error

class LoanCubit extends Cubit<LoanState> {
  final ApiService api;

  LoanCubit(this.api) : super(const LoanState());

  /// READ: ambil peminjaman milik pengguna (GET /loans).
  /// Jika [userId] diisi, hanya peminjaman milik user itu yang ditampilkan.
  Future<void> loadLoans({int? userId}) async {
    final cached = await LocalDb.instance.readLoans();
    final cachedMine = cached
        .map((row) => Loan.fromMap(row))
        .where(
          (loan) =>
              userId == null || loan.userId == null || loan.userId == userId,
        )
        .toList();
    emit(
      LoanState(
        loans: cachedMine.isNotEmpty ? cachedMine : state.loans,
        isLoading: true,
      ),
    );
    try {
      final all = await api.getLoans();
      final mine = all
          .where(
            (l) => userId == null || l.userId == null || l.userId == userId,
          )
          .toList();
      await LocalDb.instance.cacheLoans(
        mine.map((loan) => loan.toMap()).toList(),
      );
      emit(LoanState(loans: mine));
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, errorText: e.message));
    }
  }

  /// CREATE: pinjam buku (POST /loans). Mengembalikan true jika berhasil.
  Future<bool> borrowBook(int bookId) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      final loan = await api.createLoan(bookId);
      emit(
        LoanState(
          loans: [loan, ...state.loans], // taruh paling atas
          message: 'Buku berhasil dipinjam 📖',
        ),
      );
      await LocalDb.instance.cacheLoans(
        state.loans.map((item) => item.toMap()).toList(),
      );
      return true;
    } on ApiException catch (e) {
      // Contoh: 409 jika stok habis / buku sudah dipinjam
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  /// UPDATE: ubah status menjadi "Dikembalikan" (PATCH /loans/{id}).
  Future<bool> returnLoan(int id) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      final updated = await api.returnLoan(id);
      emit(
        LoanState(
          loans: _replaceLoan(updated),
          message: 'Buku berhasil dikembalikan ✅',
        ),
      );
      await LocalDb.instance.cacheLoans(
        state.loans.map((item) => item.toMap()).toList(),
      );
      return true;
    } on ApiException catch (e) {
      // Contoh: 403 jika bukan peminjamnya
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  /// DELETE: hapus peminjaman (DELETE /loans/{id}).
  Future<bool> deleteLoan(int id) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      await api.deleteLoan(id);
      emit(
        LoanState(
          loans: state.loans.where((l) => l.id != id).toList(),
          message: 'Peminjaman berhasil dihapus 🗑️',
        ),
      );
      await LocalDb.instance.cacheLoans(
        state.loans.map((item) => item.toMap()).toList(),
      );
      return true;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  /// Mengosongkan daftar (dipanggil saat logout).
  void clear() => emit(const LoanState());

  List<Loan> _replaceLoan(Loan newLoan) {
    return state.loans.map((l) => l.id == newLoan.id ? newLoan : l).toList();
  }
}
