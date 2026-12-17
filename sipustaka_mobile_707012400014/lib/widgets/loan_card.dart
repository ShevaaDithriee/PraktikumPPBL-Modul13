import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/loan.dart';
import '../utils/helpers.dart';

/// Kartu untuk menampilkan satu peminjaman milik pengguna.
class LoanCard extends StatelessWidget {
  final Loan loan;
  final String title; // judul buku
  final bool isBusy; // true saat ada proses di server
  final VoidCallback onReturn;
  final VoidCallback onDelete;

  const LoanCard({
    super.key,
    required this.loan,
    required this.title,
    required this.isBusy,
    required this.onReturn,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = loan.isReturned
        ? AppColors.success
        : const Color(0xFFFDA43C);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  loan.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.calendar_today_rounded,
            text: 'Dipinjam: ${formatTanggal(loan.tanggalPinjam)}',
          ),
          const SizedBox(height: 4),
          _InfoRow(
            icon: Icons.event_available_rounded,
            text: 'Dikembalikan: ${formatTanggal(loan.tanggalKembali)}',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!loan.isReturned)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isBusy ? null : onReturn,
                    icon: const Icon(Icons.assignment_return_rounded, size: 18),
                    label: const Text('Kembalikan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Hapus peminjaman',
                onPressed: isBusy ? null : onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textGrey),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(fontSize: 12.5, color: AppColors.textGrey),
        ),
      ],
    );
  }
}
