import 'package:flutter_test/flutter_test.dart';
import 'package:mobile11/models/post.dart';
import 'package:mobile11/models/user.dart';

// Tes sederhana untuk memastikan factory fromJson() bekerja.
void main() {
  test('User.fromJson mengubah Map menjadi objek User', () {
    final user = User.fromJson({'id': '1', 'name': 'Budi', 'email': 'budi@mail.com'});
    expect(user.id, 1);
    expect(user.name, 'Budi');
    expect(user.email, 'budi@mail.com');
  });

  test('Post.fromJson membaca lampiran yang boleh null', () {
    final post = Post.fromJson({
      'id': 1,
      'user_id': 2,
      'title': 'Belajar Laravel',
      'content': 'Isi artikel',
      'file_name': null,
      'file_url': null,
      'created_at': '2026-11-14T10:00:00.000000Z',
      'updated_at': '2026-11-14T10:00:00.000000Z',
    });
    expect(post.userId, 2);
    expect(post.hasFile, false);
    expect(post.hasImage, false);
  });

  test('Post dengan gambar dikenali sebagai gambar', () {
    final post = Post.fromJson({
      'id': 3,
      'user_id': 2,
      'title': 'Foto',
      'content': 'x',
      'file_name': 'foto.PNG',
      'file_url': 'http://192.168.1.15:8000/api/posts/3/file',
    });
    expect(post.hasFile, true);
    expect(post.hasImage, true);
  });
}
