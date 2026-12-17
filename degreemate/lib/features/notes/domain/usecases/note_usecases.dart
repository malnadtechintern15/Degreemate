import '../../../../core/errors/app_exception.dart';
import '../entities/personal_note.dart';
import '../repositories/note_repository.dart';

class NoteUseCases {
  const NoteUseCases(this._repository);

  final NoteRepository _repository;

  Future<List<PersonalNote>> getNotes({String query = '', String category = ''}) {
    return _repository.getNotes(query: query, category: category);
  }

  Future<PersonalNote> saveNote({
    int? id,
    required String title,
    required String content,
    required List<String> tags,
    required String category,
    required String colorHex,
    bool isPinned = false,
    DateTime? createdAt,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedContent = content.trim();

    if (trimmedTitle.isEmpty) {
      throw const ValidationException('Note title cannot be empty.');
    }
    if (trimmedContent.isEmpty) {
      throw const ValidationException('Note content cannot be empty.');
    }

    final cleanTags = tags
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();

    final now = DateTime.now();
    final note = PersonalNote(
      id: id ?? 0,
      title: trimmedTitle,
      content: trimmedContent,
      tags: cleanTags,
      category: category.trim().isEmpty ? 'General' : category.trim(),
      colorHex: colorHex.trim().isEmpty ? '#CCFBF1' : colorHex.trim(),
      isPinned: isPinned,
      createdAt: createdAt ?? now,
      updatedAt: now,
    );

    if (id != null && id > 0) {
      return _repository.updateNote(note);
    }
    return _repository.createNote(note);
  }

  Future<void> togglePin(int id, {required bool isPinned}) {
    return _repository.togglePin(id, isPinned: isPinned);
  }

  Future<void> deleteNote(int id) => _repository.deleteNote(id);
}

