import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../models/book.dart';
import '../models/upload_file.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';
import '../widgets/attachment_tile.dart';
import '../widgets/cover_image.dart';
import '../widgets/gradient_button.dart';

// ============================================================
// HALAMAN FORM BUKU
// ============================================================
// Satu halaman untuk dua fungsi:
//   - book == null -> TAMBAH buku (POST /api/books)
//   - book != null -> UBAH buku   (PATCH /api/books/{id})
//
// Buku boleh membawa 1 sampul (jpg, jpeg, png, maksimal 2 MB).
// Sampul dikirim dengan MultipartRequest, field file bernama "cover".

class BookFormPage extends StatefulWidget {
  final Book? book;

  const BookFormPage({super.key, this.book});

  @override
  State<BookFormPage> createState() => _BookFormPageState();
}

class _BookFormPageState extends State<BookFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _penulisController;
  late final TextEditingController _penerbitController;
  late final TextEditingController _tahunController;
  late final TextEditingController _stokController;

  UploadFile? _newCover; // sampul baru yang dipilih pengguna

  bool get isEdit => widget.book != null;

  /// Sampul lama masih dipakai? (hanya di mode ubah)
  bool get _showOldCover =>
      isEdit && widget.book!.hasCover && _newCover == null;

  @override
  void initState() {
    super.initState();
    // Jika mode ubah, isi form dengan data lama
    final book = widget.book;
    _judulController = TextEditingController(text: book?.judul ?? '');
    _penulisController = TextEditingController(text: book?.penulis ?? '');
    _penerbitController = TextEditingController(text: book?.penerbit ?? '');
    _tahunController = TextEditingController(
      text: book == null ? '' : '${book.tahunTerbit}',
    );
    _stokController = TextEditingController(
      text: book == null ? '' : '${book.stok}',
    );
  }

  @override
  void dispose() {
    _judulController.dispose();
    _penulisController.dispose();
    _penerbitController.dispose();
    _tahunController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  /// Membuka penjelajah file untuk memilih sampul
  Future<void> _pickCover() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: allowedCoverExtensions,
    );
    if (picked == null) return; // pengguna membatalkan

    // Periksa format (jpg, jpeg, png)
    if (!allowedCoverExtensions.contains(fileExtension(picked.name))) {
      showMessage('Format sampul harus jpg, jpeg, atau png', isError: true);
      return;
    }

    // Periksa ukuran (maksimal 2 MB)
    final bytes = await picked.readAsBytes();
    if (bytes.length > maxCoverSize) {
      showMessage('Ukuran sampul maksimal 2 MB', isError: true);
      return;
    }

    setState(() {
      _newCover = UploadFile(name: picked.name, bytes: bytes);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final judul = _judulController.text.trim();
    final penulis = _penulisController.text.trim();
    final penerbit = _penerbitController.text.trim();
    final tahun = _tahunController.text.trim();
    final stok = _stokController.text.trim();
    final bookCubit = context.read<BookCubit>();

    final bool success;
    if (isEdit) {
      success = await bookCubit.updateBook(
        widget.book!.id,
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahun,
        stok: stok,
        cover: _newCover,
      );
    } else {
      success = await bookCubit.createBook(
        judul: judul,
        penulis: penulis,
        penerbit: penerbit,
        tahunTerbit: tahun,
        stok: stok,
        cover: _newCover,
      );
    }

    if (success && mounted) Navigator.pop(context);
  }

  /// Validator untuk isian angka bulat. Aturan rentang sengaja
  /// diserahkan ke Laravel (error 422 tampil di SnackBar).
  String? _numberValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    if (int.tryParse(value.trim()) == null) return '$label harus berupa angka';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Ubah Buku' : 'Tambah Buku Baru'),
        foregroundColor: Colors.white,
        // AppBar dengan warna gradasi
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.mainGradient),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Kartu form
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    AppTextField(
                      controller: _judulController,
                      label: 'Judul',
                      icon: Icons.title_rounded,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Judul wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _penulisController,
                      label: 'Penulis',
                      icon: Icons.person_outline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Penulis wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _penerbitController,
                      label: 'Penerbit',
                      icon: Icons.business_rounded,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Penerbit wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _tahunController,
                      label: 'Tahun Terbit',
                      icon: Icons.calendar_today_rounded,
                      keyboardType: TextInputType.number,
                      validator: (value) =>
                          _numberValidator(value, 'Tahun terbit'),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _stokController,
                      label: 'Stok',
                      icon: Icons.inventory_2_outlined,
                      keyboardType: TextInputType.number,
                      validator: (value) => _numberValidator(value, 'Stok'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Kartu sampul
              _buildCoverCard(),
              const SizedBox(height: 28),

              BlocBuilder<BookCubit, BookState>(
                builder: (context, state) {
                  return GradientButton(
                    text: isEdit ? 'Simpan Perubahan' : 'Simpan Buku',
                    icon: isEdit ? Icons.save_rounded : Icons.send_rounded,
                    isLoading: state.isSaving,
                    onPressed: _save,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverCard() {
    final hasCover = _newCover != null || _showOldCover;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.image_outlined, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Sampul (opsional)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 1. Sampul baru yang dipilih -> pratinjau + info file
          if (_newCover != null) ...[
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  _newCover!.bytes,
                  height: 200,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 10),
            AttachmentTile(
              fileName: _newCover!.name,
              subtitle: '${_newCover!.sizeText} • sampul baru',
              trailing: IconButton(
                tooltip: 'Batal pilih',
                icon: const Icon(Icons.close_rounded, color: AppColors.danger),
                onPressed: () => setState(() => _newCover = null),
              ),
            ),
          ]
          // 2. Sampul lama (mode ubah)
          else if (_showOldCover) ...[
            Center(
              child: CoverImage(
                url: widget.book!.coverImageUrl,
                width: 140,
                height: 200,
                radius: 16,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sampul saat ini',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
          ],

          if (hasCover) const SizedBox(height: 12),

          // Tombol pilih / ganti sampul
          OutlinedButton.icon(
            onPressed: _pickCover,
            icon: Icon(
              hasCover ? Icons.swap_horiz_rounded : Icons.cloud_upload_outlined,
            ),
            label: Text(hasCover ? 'Ganti Sampul' : 'Pilih Sampul'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.5),
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'jpg, jpeg, png • maks. 2 MB',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}
