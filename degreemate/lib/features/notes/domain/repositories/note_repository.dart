import '../entities/personal_note.dart';

abstract class NoteRepository {
  Future<List<PersonalNote>> getNotes({String query = '', String category = ''});
  Future<PersonalNote> createNote(PersonalNote note);
  Future<PersonalNote> updateNote(PersonalNote note);
  Future<void> togglePin(int id, {required bool isPinned});
  Future<void> deleteNote(int id);
}

