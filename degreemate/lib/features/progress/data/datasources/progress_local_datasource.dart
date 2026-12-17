import 'package:sqflite/sqflite.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/progress_entities.dart';
import '../models/progress_models.dart';

class ProgressLocalDataSource {
  const ProgressLocalDataSource(this._db);

  final AppDatabase _db;

  Future<int> _count(Database db, String sql) async {
    return Sqflite.firstIntValue(await db.rawQuery(sql)) ?? 0;
  }

  Future<StudyProgressSummary> getProgressSummary() async {
    final db = await _db.database;

    final totalMaterials = await _count(db, 'SELECT COUNT(*) FROM study_materials');
    final materialsRead =
        await _count(db, 'SELECT COUNT(*) FROM study_materials WHERE is_read = 1');
    final totalQuizzes = await _count(db, 'SELECT COUNT(*) FROM quizzes');
    final quizzesAttempted = await _count(db, 'SELECT COUNT(*) FROM quiz_results');
    final quizzesPassed = await _count(
      db,
      "SELECT COUNT(*) FROM quiz_results WHERE status = 'Passed'",
    );
    final notesCount = await _count(db, 'SELECT COUNT(*) FROM personal_notes');
    final bookmarksCount = await _count(db, 'SELECT COUNT(*) FROM bookmarks');
    final downloadsCount = await _count(db, 'SELECT COUNT(*) FROM downloads');
    final unreadNotifs =
        await _count(db, 'SELECT COUNT(*) FROM notifications WHERE is_read = 0');

    final avgRows = await db.rawQuery(
      'SELECT COALESCE(AVG(percentage), 0.0) AS avg_pct FROM quiz_results',
    );
    final avgScore = (avgRows.first['avg_pct'] as num?)?.toDouble() ?? 0.0;

    return StudyProgressSummary(
      totalMaterials: totalMaterials,
      materialsRead: materialsRead,
      totalQuizzes: totalQuizzes,
      quizzesAttempted: quizzesAttempted,
      quizzesPassed: quizzesPassed,
      averageQuizScore: double.parse(avgScore.toStringAsFixed(1)),
      personalNotesCount: notesCount,
      bookmarksCount: bookmarksCount,
      downloadsCount: downloadsCount,
      unreadNotificationsCount: unreadNotifs,
    );
  }

  Future<List<StudyNotificationModel>> getNotifications() async {
    final db = await _db.database;
    final rows = await db.query(
      'notifications',
      orderBy: 'is_read ASC, created_at DESC, id DESC',
    );
    return rows.map(StudyNotificationModel.fromMap).toList();
  }

  Future<void> markNotificationRead(int id, {required bool isRead}) async {
    final db = await _db.database;
    await db.update(
      'notifications',
      {'is_read': isRead ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markAllNotificationsRead() async {
    final db = await _db.database;
    await db.update('notifications', {'is_read': 1});
  }

  Future<void> deleteNotification(int id) async {
    final db = await _db.database;
    await db.delete('notifications', where: 'id = ?', whereArgs: [id]);
  }
}

