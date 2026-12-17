import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/note_local_datasource.dart';
import '../../data/repositories/note_repository_impl.dart';
import '../../domain/entities/personal_note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/usecases/note_usecases.dart';

final noteLocalDataSourceProvider = Provider<NoteLocalDataSource>((ref) {
  return NoteLocalDataSource(ref.watch(appDatabaseProvider));
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl(ref.watch(noteLocalDataSourceProvider));
});

final noteUseCasesProvider = Provider<NoteUseCases>((ref) {
  return NoteUseCases(ref.watch(noteRepositoryProvider));
});

class NotesController extends StateNotifier<AsyncValue<List<PersonalNote>>> {
  NotesController(this._useCases) : super(const AsyncValue.loading()) {
    loadNotes();
  }

  final NoteUseCases _useCases;
  String _query = '';
  String _category = 'All';

  String get currentCategory => _category;
  String get currentQuery => _query;

  Future<void> loadNotes({String? query, String? category}) async {
    if (query != null) _query = query;
    if (category != null) _category = category;
    state = const AsyncValue.loading();
    try {
      final list = await _useCases.getNotes(
        query: _query,
        category: _category,
      );
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> saveNote({
    int? id,
    required String title,
    required String content,
    required List<String> tags,
    required String category,
    required String colorHex,
    bool isPinned = false,
    DateTime? createdAt,
  }) async {
    await _useCases.saveNote(
      id: id,
      title: title,
      content: content,
      tags: tags,
      category: category,
      colorHex: colorHex,
      isPinned: isPinned,
      createdAt: createdAt,
    );
    await loadNotes();
  }

  Future<void> togglePin(PersonalNote note) async {
    await _useCases.togglePin(note.id, isPinned: !note.isPinned);
    await loadNotes();
  }

  Future<void> deleteNote(int id) async {
    await _useCases.deleteNote(id);
    await loadNotes();
  }
}

final notesControllerProvider =
    StateNotifierProvider<NotesController, AsyncValue<List<PersonalNote>>>((ref) {
  return NotesController(ref.watch(noteUseCasesProvider));
});

