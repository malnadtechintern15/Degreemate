import '../entities/library_entities.dart';

abstract class LibraryRepository {
  Future<List<BookmarkItem>> getBookmarks({String itemType = 'All'});
  Future<bool> isBookmarked({required String itemType, required int itemId});
  Future<bool> toggleBookmark({
    required String itemType,
    required int itemId,
    required String title,
    required String subtitle,
  });
  Future<void> removeBookmark(int id);

  Future<List<DownloadItem>> getDownloads();
  Future<bool> isDownloaded({required String itemType, required int itemId});
  Future<DownloadItem> saveOfflineDownload({
    required String itemType,
    required int itemId,
    required String title,
    required String subtitle,
    required String bodyContent,
  });
  Future<void> removeDownload(DownloadItem item);
}

