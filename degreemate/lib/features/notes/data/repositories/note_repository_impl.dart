import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/personal_note.dart';
import '../../domain/repositories/note_repository.dart';
import '../datasources/note_local_datasource.dart';

class NoteRepositoryImpl implements NoteRepository {
  const NoteRepositoryImpl(this._dataSource);

  final NoteLocalDataSource _dataSource;

  @override
  Future<List<PersonalNote>> getNotes({
    String query = '',
    String category = '',
  }) async {
    try {
      return await _dataSource.getNotes(query: query, category: category);
    } catch (e) {
      throw DatabaseException('Failed to load personal notes.', e);
    }
  }

  @override
  Future<PersonalNote> createNote(PersonalNote note) async {
    try {
      return await _dataSource.createNote(note);
    } catch (e) {
      throw DatabaseException('Failed to create note.', e);
    }
  }

  @override
  Future<PersonalNote> updateNote(PersonalNote note) async {
    try {
      return await _dataSource.updateNote(note);
    } catch (e) {
      throw DatabaseException('Failed to update note.', e);
    }
  }

  @override
  Future<void> togglePin(int id, {required bool isPinned}) async {
    try {
      await _dataSource.togglePin(id, isPinned: isPinned);
    } catch (e) {
      throw DatabaseException('Failed to pin/unpin note.', e);
    }
  }

  @override
  Future<void> deleteNote(int id) async {
    try {
      await _dataSource.deleteNote(id);
    } catch (e) {
      throw DatabaseException('Failed to delete note.', e);
    }
  }
}

