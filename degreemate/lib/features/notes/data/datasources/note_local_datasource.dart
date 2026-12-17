import '../../../../core/database/app_database.dart';
import '../../domain/entities/personal_note.dart';
import '../models/personal_note_model.dart';

class NoteLocalDataSource {
  const NoteLocalDataSource(this._db);

  final AppDatabase _db;

  Future<List<PersonalNoteModel>> getNotes({
    String query = '',
    String category = '',
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object>[];

    if (category.isNotEmpty && category != 'All') {
      where.add('category = ?');
      args.add(category);
    }
    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(title LIKE ? OR content LIKE ? OR tags LIKE ?)');
      args.addAll(['%$q%', '%$q%', '%$q%']);
    }

    final rows = await db.query(
      'personal_notes',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'is_pinned DESC, updated_at DESC, id DESC',
    );
    return rows.map(PersonalNoteModel.fromMap).toList();
  }

  Future<PersonalNoteModel> createNote(PersonalNote note) async {
    final db = await _db.database;
    final id = await db.insert(
      'personal_notes',
      PersonalNoteModel.toInsertMap(note),
    );
    final rows = await db.query('personal_notes', where: 'id = ?', whereArgs: [id]);
    return PersonalNoteModel.fromMap(rows.first);
  }

  Future<PersonalNoteModel> updateNote(PersonalNote note) async {
    final db = await _db.database;
    await db.update(
      'personal_notes',
      {
        'title': note.title,
        'content': note.content,
        'tags': note.tags.join(', '),
        'category': note.category,
        'color_hex': note.colorHex,
        'is_pinned': note.isPinned ? 1 : 0,
        'updated_at': note.updatedAt.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [note.id],
    );
    final rows = await db.query(
      'personal_notes',
      where: 'id = ?',
      whereArgs: [note.id],
    );
    return PersonalNoteModel.fromMap(rows.first);
  }

  Future<void> togglePin(int id, {required bool isPinned}) async {
    final db = await _db.database;
    await db.update(
      'personal_notes',
      {
        'is_pinned': isPinned ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteNote(int id) async {
    final db = await _db.database;
    await db.delete('personal_notes', where: 'id = ?', whereArgs: [id]);
  }
}

