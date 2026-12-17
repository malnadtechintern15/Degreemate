import '../../domain/entities/library_entities.dart';

class BookmarkItemModel extends BookmarkItem {
  const BookmarkItemModel({
    required super.id,
    required super.itemType,
    required super.itemId,
    required super.title,
    required super.subtitle,
    required super.createdAt,
  });

  factory BookmarkItemModel.fromMap(Map<String, Object?> map) {
    return BookmarkItemModel(
      id: (map['id'] as num).toInt(),
      itemType: map['item_type'] as String,
      itemId: (map['item_id'] as num).toInt(),
      title: map['title'] as String,
      subtitle: map['subtitle'] as String,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class DownloadItemModel extends DownloadItem {
  const DownloadItemModel({
    required super.id,
    required super.itemType,
    required super.itemId,
    required super.title,
    required super.subtitle,
    required super.localPath,
    required super.fileSizeBytes,
    required super.downloadedAt,
  });

  factory DownloadItemModel.fromMap(Map<String, Object?> map) {
    return DownloadItemModel(
      id: (map['id'] as num).toInt(),
      itemType: map['item_type'] as String,
      itemId: (map['item_id'] as num).toInt(),
      title: map['title'] as String,
      subtitle: map['subtitle'] as String,
      localPath: map['local_path'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      downloadedAt: DateTime.tryParse(map['downloaded_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

