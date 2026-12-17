import '../entities/progress_entities.dart';

abstract class ProgressRepository {
  Future<StudyProgressSummary> getProgressSummary();
  Future<List<StudyNotification>> getNotifications();
  Future<void> markNotificationRead(int id, {required bool isRead});
  Future<void> markAllNotificationsRead();
  Future<void> deleteNotification(int id);
}

