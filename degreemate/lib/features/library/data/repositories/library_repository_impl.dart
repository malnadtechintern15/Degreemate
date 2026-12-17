import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/library_entities.dart';
import '../../domain/repositories/library_repository.dart';
import '../datasources/library_local_datasource.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  const LibraryRepositoryImpl(this._dataSource);

  final LibraryLocalDataSource _dataSource;

  @override
  Future<List<BookmarkItem>> getBookmarks({String itemType = 'All'}) async {
    try {
      return await _dataSource.getBookmarks(itemType: itemType);
    } catch (e) {
      throw DatabaseException('Failed to load bookmarks.', e);
    }
  }

  @override
  Future<bool> isBookmarked({required String itemType, required int itemId}) async {
    try {
      return await _dataSource.isBookmarked(itemType: itemType, itemId: itemId);
    } catch (e) {
      throw DatabaseException('Failed to check bookmark state.', e);
    }
  }

  @override
  Future<bool> toggleBookmark({
    required String itemType,
    required int itemId,
    required String title,
    required String subtitle,
  }) async {
    try {
      return await _dataSource.toggleBookmark(
        itemType: itemType,
        itemId: itemId,
        title: title,
        subtitle: subtitle,
      );
    } catch (e) {
      throw DatabaseException('Failed to toggle bookmark.', e);
    }
  }

  @override
  Future<void> removeBookmark(int id) async {
    try {
      await _dataSource.removeBookmark(id);
    } catch (e) {
      throw DatabaseException('Failed to delete bookmark.', e);
    }
  }

  @override
  Future<List<DownloadItem>> getDownloads() async {
    try {
      return await _dataSource.getDownloads();
    } catch (e) {
      throw DatabaseException('Failed to load offline downloads.', e);
    }
  }

  @override
  Future<bool> isDownloaded({required String itemType, required int itemId}) async {
    try {
      return await _dataSource.isDownloaded(itemType: itemType, itemId: itemId);
    } catch (e) {
      throw DatabaseException('Failed to check download status.', e);
    }
  }

  @override
  Future<DownloadItem> saveOfflineDownload({
    required String itemType,
    required int itemId,
    required String title,
    required String subtitle,
    required String bodyContent,
  }) async {
    try {
      return await _dataSource.saveOfflineDownload(
        itemType: itemType,
        itemId: itemId,
        title: title,
        subtitle: subtitle,
        bodyContent: bodyContent,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw StorageException('Failed to save offline PDF download.', e);
    }
  }

  @override
  Future<void> removeDownload(DownloadItem item) async {
    try {
      await _dataSource.removeDownload(item);
    } on AppException {
      rethrow;
    } catch (e) {
      throw StorageException('Failed to remove offline download.', e);
    }
  }
}

