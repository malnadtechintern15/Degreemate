import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/progress_entities.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_local_datasource.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  const ProgressRepositoryImpl(this._dataSource);

  final ProgressLocalDataSource _dataSource;

  @override
  Future<StudyProgressSummary> getProgressSummary() async {
    try {
      return await _dataSource.getProgressSummary();
    } catch (e) {
      throw DatabaseException('Failed to calculate study progress.', e);
    }
  }

  @override
  Future<List<StudyNotification>> getNotifications() async {
    try {
      return await _dataSource.getNotifications();
    } catch (e) {
      throw DatabaseException('Failed to fetch notifications.', e);
    }
  }

  @override
  Future<void> markNotificationRead(int id, {required bool isRead}) async {
    try {
      await _dataSource.markNotificationRead(id, isRead: isRead);
    } catch (e) {
      throw DatabaseException('Failed to update notification.', e);
    }
  }

  @override
  Future<void> markAllNotificationsRead() async {
    try {
      await _dataSource.markAllNotificationsRead();
    } catch (e) {
      throw DatabaseException('Failed to update notifications.', e);
    }
  }

  @override
  Future<void> deleteNotification(int id) async {
    try {
      await _dataSource.deleteNotification(id);
    } catch (e) {
      throw DatabaseException('Failed to delete notification.', e);
    }
  }
}

