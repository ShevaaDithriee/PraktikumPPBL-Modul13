import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../models/book.dart';
import '../utils/helpers.dart';
import '../widgets/cover_image.dart';
import '../widgets/gradient_button.dart';
import 'book_form_page.dart';
import 'login_page.dart';

// ============================================================
// HALAMAN DETAIL BUKU (GET /api/books/{id})
// ============================================================
// - Detail bisa dilihat tanpa login.
// - Tombol Ubah & Hapus hanya muncul setelah login.
// - Tombol Pinjam Buku membutuhkan login (POST /api/loans).

class BookDetailPage extends StatelessWidget {
  final Book book;

  const BookDetailPage({super.key, required this.book});

  Future<void> _confirmDelete(BuildContext context, Book book) async {
    // Tampilkan dialog konfirmasi
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.delete_forever_rounded,
          color: AppColors.danger,
          size: 48,
        ),
        title: const Text('Hapus Buku?'),
        content: Text(
          '"${book.judul}" akan dihapus permanen.',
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

    final success = await context.read<BookCubit>().deleteBook(book.id);
    if (success && context.mounted) Navigator.pop(context);
  }

  Future<void> _borrow(BuildContext context, Book book) async {
    final isLoggedIn = context.read<AuthCubit>().state.isLoggedIn;
    if (!isLoggedIn) {
      // Belum login -> ke halaman login
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      return;
    }

    final success = await context.read<LoanCubit>().borrowBook(book.id);
    // Stok buku berkurang di server, muat ulang daftar buku
    if (success && context.mounted) context.read<BookCubit>().loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookCubit, BookState>(
      builder: (context, state) {
        // Ambil versi terbaru buku dari Cubit (misal setelah diubah)
        final current = state.books.firstWhere(
          (b) => b.id == book.id,
          orElse: () => book,
        );

        final isLoggedIn = context.watch<AuthCubit>().state.isLoggedIn;
        final loanSaving = context.watch<LoanCubit>().state.isSaving;

        return Scaffold(
          body: Column(
            children: [
              _buildHeader(context, current, isLoggedIn),
              if (state.isSaving || loanSaving) const LinearProgressIndicator(),
              Expanded(child: _buildContent(context, current, loanSaving)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, Book book, bool isLoggedIn) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12, topPadding + 8, 12, 28),
      decoration: const BoxDecoration(
        gradient: AppColors.mainGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris tombol: kembali, ubah, hapus
          Row(
            children: [
              _CircleButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
              const Spacer(),
              // Ubah & hapus hanya muncul setelah login
              if (isLoggedIn) ...[
                _CircleButton(
                  icon: Icons.edit_rounded,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BookFormPage(book: book)),
                  ),
                ),
                const SizedBox(width: 8),
                _CircleButton(
                  icon: Icons.delete_rounded,
                  onTap: () => _confirmDelete(context, book),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Label(text: 'Buku #${book.id}'),
                const SizedBox(height: 12),
                Text(
                  book.judul,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  book.penulis,
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, Book book, bool loanSaving) {
    return RefreshIndicator(
      // Tarik ke bawah untuk mengambil data terbaru dari server
      onRefresh: () => context.read<BookCubit>().loadBookDetail(book.id),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Sampul buku (GET /api/books/{id}/cover)
          if (book.hasCover) ...[
            Center(
              child: CoverImage(
                url: book.coverImageUrl,
                width: 180,
                height: 250,
                radius: 20,
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Kartu informasi buku
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'Informasi Buku',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28),
                _InfoRow(label: 'Penulis', value: book.penulis),
                _InfoRow(label: 'Penerbit', value: book.penerbit),
                _InfoRow(label: 'Tahun Terbit', value: '${book.tahunTerbit}'),
                _InfoRow(
                  label: 'Stok',
                  value: book.isAvailable ? '${book.stok} buku' : 'Habis',
                  valueColor: book.isAvailable
                      ? AppColors.success
                      : AppColors.danger,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Tombol pinjam
          GradientButton(
            text: book.isAvailable ? 'Pinjam Buku' : 'Stok Habis',
            icon: Icons.bookmark_add_rounded,
            isLoading: loanSaving,
            onPressed: book.isAvailable
                ? () => _borrow(context, book)
                : () => showMessage('Stok buku habis', isError: true),
          ),
        ],
      ),
    );
  }
}

/// Satu baris informasi: label di kiri, nilai di kanan
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textGrey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol bulat transparan di header
class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onTap,
      ),
    );
  }
}

/// Label kecil di header
class _Label extends StatelessWidget {
  final String text;

  const _Label({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
