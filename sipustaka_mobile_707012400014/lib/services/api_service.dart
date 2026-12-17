import 'dart:convert';

import 'package:http/http.dart' as http;

import 'local_db.dart';

import '../config/api_config.dart';
import '../models/book.dart';
import '../models/loan.dart';
import '../models/upload_file.dart';
import '../models/user.dart';

// ============================================================
// API SERVICE
// ============================================================
// Semua komunikasi dengan REST API SiPustaka (Laravel, Modul 11)
// ada di file ini.
//
// | Method | Endpoint             | Butuh token? |
// |--------|----------------------|--------------|
// | POST   | /auth/register       | Tidak        |
// | POST   | /auth/login          | Tidak        |
// | GET    | /auth/me             | Ya           |
// | POST   | /auth/logout         | Ya           |
// | GET    | /books               | Tidak        |
// | GET    | /books/{id}          | Tidak        |
// | POST   | /books               | Ya           |
// | PATCH  | /books/{id}          | Ya           |
// | DELETE | /books/{id}          | Ya           |
// | GET    | /books/{id}/cover    | Tidak        | <- tampilkan sampul
// | GET    | /loans               | Ya           | <- peminjaman milik sendiri
// | POST   | /loans               | Ya           |
// | PATCH  | /loans/{id}          | Ya           |
// | DELETE | /loans/{id}          | Ya           |
//
// Tambah & ubah buku dikirim sebagai multipart/form-data
// (bukan JSON) agar bisa sekaligus membawa sampul.

/// Error yang dikirim ketika request ke API gagal.
class ApiException implements Exception {
  final String message;
  final int statusCode; // 0 artinya tidak bisa terhubung ke server

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiService {
  final http.Client client;

  ApiService({http.Client? client}) : client = client ?? http.Client();

  // ----------------------------------------------------------
  // 1. MENYIMPAN TOKEN (agar tetap login walau aplikasi ditutup)
  // ----------------------------------------------------------
  Future<String?> getToken() => LocalDb.instance.getToken();

  Future<void> saveToken(String token) => LocalDb.instance.saveToken(token);

  Future<void> removeToken() => LocalDb.instance.clearSession();

  // ----------------------------------------------------------
  // 2. FUNGSI BANTUAN
  // ----------------------------------------------------------

  /// Membuat URL lengkap, contoh: '/books' -> http://IP:8000/api/books
  Uri _url(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  /// Tanggal hari ini dalam format API, contoh: "2026-11-14"
  String _today() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }

  /// Header yang dikirim di setiap request.
  /// Jika [withToken] true, token ditambahkan: `Authorization: Bearer <token>`
  Future<Map<String, String>> _headers({bool withToken = false}) async {
    final headers = {
      'Accept': 'application/json', // agar Laravel membalas dalam JSON
      'Content-Type': 'application/json',
    };
    if (withToken) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Jika Laravel membungkus hasil dalam {"data": ...}, ambil isinya.
  dynamic _unwrap(dynamic data) {
    if (data is Map && data['id'] == null && data['data'] != null) {
      return data['data'];
    }
    return data;
  }

  /// Pesan bawaan bila Laravel tidak mengirim pesan error.
  String _defaultMessage(int statusCode) {
    switch (statusCode) {
      case 401:
        return 'Sesi login habis, silakan login ulang';
      case 403:
        return 'Anda tidak memiliki akses untuk aksi ini';
      case 404:
        return 'Data tidak ditemukan';
      case 409:
        return 'Data bentrok dengan data yang sudah ada';
      case 422:
        return 'Data yang dikirim tidak valid';
      default:
        return 'Terjadi kesalahan (kode $statusCode)';
    }
  }

  /// Mengirim request lalu memeriksa hasilnya.
  /// - Status 200-299 -> kembalikan data JSON
  /// - Status lainnya -> lempar ApiException berisi pesan error
  ///   (401, 403, 404, 409, 422 ditangani satu per satu)
  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 10));
    } catch (e) {
      throw ApiException(
        'Tidak bisa terhubung ke server.\n'
        'Pastikan Laravel berjalan di ${ApiConfig.baseUrl}',
        0,
      );
    }

    // Ubah teks JSON menjadi Map / List
    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    // Berhasil
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    // Gagal: ambil pesan error dari Laravel
    final code = response.statusCode;
    String message = _defaultMessage(code);

    if (data is Map && data['message'] == 'Unauthenticated.') {
      // 401 dari middleware auth:sanctum (token salah / sudah logout)
      message = 'Sesi login habis, silakan login ulang';
    } else if (code == 422 && data is Map && data['errors'] is Map) {
      // Error validasi 422, contoh: {"errors": {"judul": ["..."]}}
      final errors = data['errors'] as Map;
      message = errors.values
          .map((e) => e is List && e.isNotEmpty ? e.first : e)
          .join('\n');
    } else if (data is Map && data['message'] != null) {
      // 401 (login salah), 403, 404, 409: pakai pesan dari Laravel
      message = data['message'].toString();
    }
    throw ApiException(message, code);
  }

  // ----------------------------------------------------------
  // 3. AUTENTIKASI
  // ----------------------------------------------------------
  Future<void> register(String name, String email, String password) async {
    await _send(
      () async => client.post(
        _url('/auth/register'),
        headers: await _headers(),
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      ),
    );
  }

  Future<User> login(String email, String password) async {
    final data = await _send(
      () async => client.post(
        _url('/auth/login'),
        headers: await _headers(),
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );

    // Simpan token dari Laravel Sanctum
    await saveToken(data['access_token']);
    return User.fromJson(data['user']);
  }

  Future<User> getMe() async {
    final data = await _send(
      () async => client.get(
        _url('/auth/me'),
        headers: await _headers(withToken: true),
      ),
    );
    return User.fromJson(_unwrap(data));
  }

  Future<void> logout() async {
    try {
      await _send(
        () async => client.post(
          _url('/auth/logout'),
          headers: await _headers(withToken: true),
        ),
      );
    } finally {
      // Token di HP tetap dihapus walaupun request gagal
      await removeToken();
    }
  }

  // ----------------------------------------------------------
  // 4. CRUD BUKU
  // ----------------------------------------------------------
  Future<List<Book>> getBooks() async {
    final data = await _send(
      () async => client.get(_url('/books'), headers: await _headers()),
    );
    // data berupa List, ubah setiap item menjadi objek Book
    return (_unwrap(data) as List).map((item) => Book.fromJson(item)).toList();
  }

  Future<Book> getBook(int id) async {
    final data = await _send(
      () async => client.get(_url('/books/$id'), headers: await _headers()),
    );
    return Book.fromJson(_unwrap(data));
  }

  /// Mengirim form + sampul (multipart/form-data).
  /// Dipakai untuk tambah dan ubah buku.
  Future<http.Response> _sendMultipart(
    String path,
    Map<String, String> fields,
    UploadFile? cover,
  ) async {
    final request = http.MultipartRequest('POST', _url(path));

    final headers = await _headers(withToken: true);
    headers.remove('Content-Type'); // diisi otomatis: multipart/form-data
    request.headers.addAll(headers);

    request.fields.addAll(fields); // data teks: judul, penulis, dll.

    if (cover != null) {
      // 'cover' harus sama dengan nama field di Laravel: $request->file('cover')
      request.files.add(
        http.MultipartFile.fromBytes(
          'cover',
          cover.bytes,
          filename: cover.name,
        ),
      );
    }

    final streamed = await client.send(request);
    return http.Response.fromStream(streamed);
  }

  /// CREATE: POST /books (sampul boleh null)
  Future<Book> createBook({
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
  }) async {
    final data = await _send(
      () => _sendMultipart('/books', {
        'judul': judul,
        'penulis': penulis,
        'penerbit': penerbit,
        'tahun_terbit': tahunTerbit,
        'stok': stok,
      }, cover),
    );
    return Book.fromJson(_unwrap(data));
  }

  /// UPDATE: PATCH /books/{id}
  ///
  /// PHP tidak bisa membaca file dari request PATCH, jadi kita kirim
  /// POST dengan field `_method=PATCH` (method spoofing Laravel).
  /// - [cover] : sampul baru untuk mengganti sampul lama
  Future<Book> updateBook(
    int id, {
    required String judul,
    required String penulis,
    required String penerbit,
    required String tahunTerbit,
    required String stok,
    UploadFile? cover,
  }) async {
    final data = await _send(
      () => _sendMultipart('/books/$id', {
        '_method': 'PATCH',
        'judul': judul,
        'penulis': penulis,
        'penerbit': penerbit,
        'tahun_terbit': tahunTerbit,
        'stok': stok,
      }, cover),
    );
    return Book.fromJson(_unwrap(data));
  }

  Future<void> deleteBook(int id) async {
    await _send(
      () async => client.delete(
        _url('/books/$id'),
        headers: await _headers(withToken: true),
      ),
    );
  }

  // ----------------------------------------------------------
  // 5. PEMINJAMAN
  // ----------------------------------------------------------

  /// Daftar peminjaman milik pengguna yang login
  Future<List<Loan>> getLoans() async {
    final data = await _send(
      () async =>
          client.get(_url('/loans'), headers: await _headers(withToken: true)),
    );
    return (_unwrap(data) as List).map((item) => Loan.fromJson(item)).toList();
  }

  /// Meminjam buku: POST /loans
  Future<Loan> createLoan(int bookId) async {
    final data = await _send(
      () async => client.post(
        _url('/loans'),
        headers: await _headers(withToken: true),
        body: jsonEncode({'book_id': bookId, 'tanggal_pinjam': _today()}),
      ),
    );
    return Loan.fromJson(_unwrap(data));
  }

  /// Mengubah status menjadi "Dikembalikan": PATCH /loans/{id}
  Future<Loan> returnLoan(int id) async {
    final data = await _send(
      () async => client.patch(
        _url('/loans/$id'),
        headers: await _headers(withToken: true),
        body: jsonEncode({
          'status': Loan.statusDikembalikan,
          'tanggal_kembali': _today(),
        }),
      ),
    );
    return Loan.fromJson(_unwrap(data));
  }

  /// Menghapus peminjaman: DELETE /loans/{id}
  Future<void> deleteLoan(int id) async {
    await _send(
      () async => client.delete(
        _url('/loans/$id'),
        headers: await _headers(withToken: true),
      ),
    );
  }
}
