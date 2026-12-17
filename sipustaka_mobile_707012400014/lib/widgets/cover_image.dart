import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Menampilkan sampul buku dari server (GET /api/books/{id}/cover).
/// Jika [url] null atau gagal dimuat, tampil kotak abu-abu dengan ikon buku.
class CoverImage extends StatelessWidget {
  final String? url;
  final double width;
  final double height;
  final double radius;
  final BoxFit fit;

  const CoverImage({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.radius = 12,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        Icons.menu_book_rounded,
        color: AppColors.primary,
        size: (width < height ? width : height) * 0.45,
      ),
    );

    if (url == null) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url!,
        width: width,
        height: height,
        fit: fit,
        // Saat gambar masih dimuat
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          );
        },
        // Jika gambar gagal dimuat
        errorBuilder: (context, error, stackTrace) => placeholder,
      ),
    );
  }
}
