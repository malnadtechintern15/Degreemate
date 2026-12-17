class BookmarkItem {
  const BookmarkItem({
    required this.id,
    required this.itemType,
    required this.itemId,
    required this.title,
    required this.subtitle,
    required this.createdAt,
  });

  final int id;
  final String itemType; // 'material' | 'question_paper' | 'important_qa' | 'quiz'
  final int itemId;
  final String title;
  final String subtitle;
  final DateTime createdAt;
}

class DownloadItem {
  const DownloadItem({
    required this.id,
    required this.itemType,
    required this.itemId,
    required this.title,
    required this.subtitle,
    required this.localPath,
    required this.fileSizeBytes,
    required this.downloadedAt,
  });

  final int id;
  final String itemType;
  final int itemId;
  final String title;
  final String subtitle;
  final String localPath;
  final int fileSizeBytes;
  final DateTime downloadedAt;
}

