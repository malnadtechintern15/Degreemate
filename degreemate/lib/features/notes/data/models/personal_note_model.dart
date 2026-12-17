import '../../domain/entities/personal_note.dart';

class PersonalNoteModel extends PersonalNote {
  const PersonalNoteModel({
    required super.id,
    required super.title,
    required super.content,
    required super.tags,
    required super.category,
    required super.colorHex,
    required super.isPinned,
    required super.createdAt,
    required super.updatedAt,
  });

  factory PersonalNoteModel.fromMap(Map<String, Object?> map) {
    final rawTags = map['tags'] as String? ?? '';
    final parsedTags = rawTags
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return PersonalNoteModel(
      id: (map['id'] as num).toInt(),
      title: map['title'] as String,
      content: map['content'] as String,
      tags: parsedTags,
      category: map['category'] as String,
      colorHex: map['color_hex'] as String,
      isPinned: ((map['is_pinned'] as num?)?.toInt() ?? 0) == 1,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  static Map<String, Object?> toInsertMap(PersonalNote note) {
    return {
      'title': note.title,
      'content': note.content,
      'tags': note.tags.join(', '),
      'category': note.category,
      'color_hex': note.colorHex,
      'is_pinned': note.isPinned ? 1 : 0,
      'created_at': note.createdAt.toIso8601String(),
      'updated_at': note.updatedAt.toIso8601String(),
    };
  }
}

