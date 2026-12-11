import 'package:flutter_test/flutter_test.dart';
import 'package:student_notes_manager/models/note.dart';
import 'package:student_notes_manager/models/post.dart';

void main() {
  test('Note round-trips through toJson / fromJson', () {
    final note = Note(
      title: 'Lab 10',
      description: 'Forms + storage',
      category: 'Study',
    );
    final copy = Note.fromJson(note.toJson());
    expect(copy.title, 'Lab 10');
    expect(copy.description, 'Forms + storage');
    expect(copy.category, 'Study');
  });

  test('Note.fromJson uses empty strings for missing keys', () {
    final note = Note.fromJson({});
    expect(note.title, '');
    expect(note.category, '');
  });

  test('Post.fromJson maps the API fields', () {
    final post = Post.fromJson({
      'userId': 1,
      'id': 7,
      'title': 't',
      'body': 'b',
    });
    expect(post.id, 7);
    expect(post.title, 't');
    expect(post.body, 'b');
  });
}
