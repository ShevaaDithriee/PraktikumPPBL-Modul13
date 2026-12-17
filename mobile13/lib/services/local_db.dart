import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();
  Database? _db;
  Future<Database> get database async => _db ??= await _open();
  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'blog_post.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE session (id INTEGER PRIMARY KEY, token TEXT, user_id INTEGER, name TEXT, email TEXT)',
        );
        await db.execute(
          'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)',
        );
        await db.execute(
          'CREATE TABLE posts (id INTEGER PRIMARY KEY, user_id INTEGER, title TEXT, content TEXT, file_name TEXT, file_url TEXT, created_at TEXT, updated_at TEXT)',
        );
        await db.execute(
          'CREATE TABLE books (id INTEGER PRIMARY KEY, judul TEXT, penulis TEXT, penerbit TEXT, tahun_terbit INTEGER, stok INTEGER, cover_url TEXT, updated_at TEXT)',
        );
        await db.execute(
          'CREATE TABLE loans (id INTEGER PRIMARY KEY, book_id INTEGER, user_id INTEGER, tanggal_pinjam TEXT, tanggal_kembali TEXT, status TEXT, book_title TEXT)',
        );
      },
    );
  }

  Future<void> saveToken(String token) async => (await database).insert(
    'session',
    {'id': 1, 'token': token},
    conflictAlgorithm: ConflictAlgorithm.replace,
  );
  Future<String?> getToken() async {
    final r = await (await database).query('session', where: 'id=1');
    return r.isEmpty ? null : r.first['token'] as String?;
  }

  Future<void> clearSession() async => (await database).delete('session');
  Future<void> saveUser(Map<String, Object?> user) async =>
      (await database).update('session', {
        'user_id': user['id'],
        'name': user['name'],
        'email': user['email'],
      }, where: 'id=1');
  Future<Map<String, Object?>?> readUser() async {
    final r = await (await database).query('session', where: 'id=1');
    return r.isEmpty ? null : r.first;
  }

  Future<void> saveSetting(String key, String value) async =>
      (await database).insert('settings', {
        'key': key,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
  Future<String?> getSetting(String key) async {
    final r = await (await database).query(
      'settings',
      where: 'key=?',
      whereArgs: [key],
    );
    return r.isEmpty ? null : r.first['value'] as String?;
  }

  Future<void> cachePosts(List<Map<String, dynamic>> rows) async =>
      _replace('posts', rows);
  Future<List<Map<String, Object?>>> readPosts() async =>
      (await database).query('posts', orderBy: 'id DESC');
  Future<void> cacheBooks(List<Map<String, dynamic>> rows) async =>
      _replace('books', rows);
  Future<List<Map<String, Object?>>> readBooks() async =>
      (await database).query('books', orderBy: 'id DESC');
  Future<void> cacheLoans(List<Map<String, dynamic>> rows) async =>
      _replace('loans', rows);
  Future<List<Map<String, Object?>>> readLoans() async =>
      (await database).query('loans', orderBy: 'id DESC');
  Future<void> _replace(String table, List<Map<String, dynamic>> rows) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(table);
      for (final row in rows) {
        await txn.insert(
          table,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
