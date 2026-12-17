class PersonalNote {
  const PersonalNote({
    required this.id,
    required this.title,
    required this.content,
    required this.tags,
    required this.category,
    required this.colorHex,
    required this.isPinned,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String content;
  final List<String> tags;
  final String category;
  final String colorHex;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  PersonalNote copyWith({
    int? id,
    String? title,
    String? content,
    List<String>? tags,
    String? category,
    String? colorHex,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PersonalNote(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      tags: tags ?? this.tags,
      category: category ?? this.category,
      colorHex: colorHex ?? this.colorHex,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

