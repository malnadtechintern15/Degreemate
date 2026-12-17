import '../../../../core/database/app_database.dart';
import '../../../../core/services/pdf_file_service.dart';
import '../../domain/entities/library_entities.dart';
import '../models/library_models.dart';

class LibraryLocalDataSource {
  const LibraryLocalDataSource(this._db, this._pdfService);

  final AppDatabase _db;
  final PdfFileService _pdfService;

  Future<List<BookmarkItemModel>> getBookmarks({String itemType = 'All'}) async {
    final db = await _db.database;
    final rows = itemType == 'All'
        ? await db.query('bookmarks', orderBy: 'created_at DESC, id DESC')
        : await db.query(
            'bookmarks',
            where: 'item_type = ?',
            whereArgs: [itemType],
            orderBy: 'created_at DESC, id DESC',
          );
    return rows.map(BookmarkItemModel.fromMap).toList();
  }

  Future<bool> isBookmarked({
    required String itemType,
    required int itemId,
  }) async {
    final db = await _db.database;
    final rows = await db.query(
      'bookmarks',
      columns: ['id'],
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> toggleBookmark({
    required String itemType,
    required int itemId,
    required String title,
    required String subtitle,
  }) async {
    final db = await _db.database;
    final existing = await db.query(
      'bookmarks',
      columns: ['id'],
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      await db.delete(
        'bookmarks',
        where: 'item_type = ? AND item_id = ?',
        whereArgs: [itemType, itemId],
      );
      return false;
    }

    await db.insert('bookmarks', {
      'item_type': itemType,
      'item_id': itemId,
      'title': title,
      'subtitle': subtitle,
      'created_at': DateTime.now().toIso8601String(),
    });
    return true;
  }

  Future<void> removeBookmark(int id) async {
    final db = await _db.database;
    await db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<DownloadItemModel>> getDownloads() async {
    final db = await _db.database;
    final rows = await db.query(
      'downloads',
      orderBy: 'downloaded_at DESC, id DESC',
    );
    return rows.map(DownloadItemModel.fromMap).toList();
  }

  Future<bool> isDownloaded({
    required String itemType,
    required int itemId,
  }) async {
    final db = await _db.database;
    final rows = await db.query(
      'downloads',
      columns: ['id'],
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<DownloadItemModel> saveOfflineDownload({
    required String itemType,
    required int itemId,
    required String title,
    required String subtitle,
    required String bodyContent,
  }) async {
    final saved = await _pdfService.saveOfflinePdf(
      fileKey: '${itemType}_$itemId',
      title: title,
      subtitle: subtitle,
      bodyContent: bodyContent,
    );

    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    final existing = await db.query(
      'downloads',
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final id = (existing.first['id'] as num).toInt();
      await db.update(
        'downloads',
        {
          'title': title,
          'subtitle': subtitle,
          'local_path': saved.localPath,
          'file_size_bytes': saved.fileSizeBytes,
          'downloaded_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      final updated = await db.query('downloads', where: 'id = ?', whereArgs: [id]);
      return DownloadItemModel.fromMap(updated.first);
    }

    final id = await db.insert('downloads', {
      'item_type': itemType,
      'item_id': itemId,
      'title': title,
      'subtitle': subtitle,
      'local_path': saved.localPath,
      'file_size_bytes': saved.fileSizeBytes,
      'downloaded_at': now,
    });
    final inserted = await db.query('downloads', where: 'id = ?', whereArgs: [id]);
    return DownloadItemModel.fromMap(inserted.first);
  }

  Future<void> removeDownload(DownloadItem item) async {
    await _pdfService.deleteLocalPdf(item.localPath);
    final db = await _db.database;
    await db.delete('downloads', where: 'id = ?', whereArgs: [item.id]);
  }
}

