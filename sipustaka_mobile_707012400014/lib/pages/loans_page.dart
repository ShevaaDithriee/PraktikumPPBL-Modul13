import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/book_cubit.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../models/loan.dart';
import '../models/user.dart';
import '../widgets/info_view.dart';
import '../widgets/loan_card.dart';

// ============================================================
// DAFTAR PEMINJAMAN MILIK PENGGUNA (tab "Peminjaman")
// ============================================================
// GET /api/loans, PATCH /api/loans/{id}, DELETE /api/loans/{id}
// Hanya untuk pengguna yang sudah login.

class LoansView extends StatelessWidget {
  final User? user;
  final VoidCallback onLoginTap;

  const LoansView({super.key, required this.user, required this.onLoginTap});

  /// Judul buku: dari relasi API, jika tidak ada cari di daftar buku.
  String _titleOf(BuildContext context, Loan loan) {
    if (loan.bookTitle != null) return loan.bookTitle!;
    final books = context.read<BookCubit>().state.books;
    for (final book in books) {
      if (book.id == loan.bookId) return book.judul;
    }
    return 'Buku #${loan.bookId}';
  }

  Future<void> _return(BuildContext context, Loan loan) async {
    final success = await context.read<LoanCubit>().returnLoan(loan.id);
    // Stok buku bertambah di server, muat ulang daftar buku
    if (success && context.mounted) context.read<BookCubit>().loadBooks();
  }

  Future<void> _confirmDelete(BuildContext context, Loan loan) async {
    final title = _titleOf(context, loan);

    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.delete_forever_rounded,
          color: AppColors.danger,
          size: 48,
        ),
        title: const Text('Hapus Peminjaman?'),
        content: Text(
          'Riwayat peminjaman "$title" akan dihapus.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin != true || !context.mounted) return;

    final success = await context.read<LoanCubit>().deleteLoan(loan.id);
    if (success && context.mounted) context.read<BookCubit>().loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    // Belum login -> ajak login
    if (user == null) {
      return InfoView(
        icon: Icons.lock_outline_rounded,
        title: 'Login diperlukan',
        subtitle: 'Masuk dulu untuk melihat dan mengelola peminjaman Anda.',
        buttonText: 'Login',
        buttonIcon: Icons.login_rounded,
        onPressed: onLoginTap,
      );
    }

    return BlocBuilder<LoanCubit, LoanState>(
      builder: (context, state) {
        final loanCubit = context.read<LoanCubit>();
        Future<void> reload() => loanCubit.loadLoans(userId: user!.id);

        // 1. Sedang memuat
        if (state.isLoading && state.loans.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        // 2. Gagal memuat
        if (state.errorText != null && state.loans.isEmpty) {
          return InfoView(
            icon: Icons.cloud_off_rounded,
            title: 'Oops, gagal terhubung',
            subtitle: state.errorText!,
            buttonText: 'Coba Lagi',
            onPressed: reload,
          );
        }

        // 3. Data kosong
        if (state.loans.isEmpty) {
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              children: const [
                SizedBox(height: 40),
                InfoView(
                  icon: Icons.bookmark_border_rounded,
                  title: 'Belum ada peminjaman',
                  subtitle:
                      'Pilih buku di tab Buku, lalu ketuk Pinjam Buku. 📖',
                ),
              ],
            ),
          );
        }

        // 4. Tampilkan daftar peminjaman (tarik ke bawah untuk refresh)
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            itemCount: state.loans.length + 1, // +1 untuk judul
            itemBuilder: (context, index) {
              if (index == 0) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Text(
                    'Peminjaman Saya 🔖',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                );
              }

              final loan = state.loans[index - 1];
              return LoanCard(
                loan: loan,
                title: _titleOf(context, loan),
                isBusy: state.isSaving,
                onReturn: () => _return(context, loan),
                onDelete: () => _confirmDelete(context, loan),
              );
            },
          ),
        );
      },
    );
  }
}
