import '../models/loan.dart';

// ============================================================
// STATE PEMINJAMAN
// ============================================================

class LoanState {
  final List<Loan> loans; // daftar peminjaman milik pengguna
  final bool isLoading; // sedang mengambil daftar peminjaman
  final bool isSaving; // sedang pinjam / kembalikan / hapus
  final String? errorText; // error saat memuat daftar (tampil di layar)
  final String? message; // pesan untuk SnackBar
  final bool isError; // true = pesan error (merah)

  const LoanState({
    this.loans = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorText,
    this.message,
    this.isError = false,
  });

  /// Jumlah buku yang sedang dipinjam (belum dikembalikan)
  int get activeCount => loans.where((l) => !l.isReturned).length;
}
