import '../../domain/entities/progress_entities.dart';

class StudyNotificationModel extends StudyNotification {
  const StudyNotificationModel({
    required super.id,
    required super.title,
    required super.message,
    required super.notificationType,
    required super.isRead,
    required super.createdAt,
  });

  factory StudyNotificationModel.fromMap(Map<String, Object?> map) {
    return StudyNotificationModel(
      id: (map['id'] as num).toInt(),
      title: map['title'] as String,
      message: map['message'] as String,
      notificationType: map['notification_type'] as String,
      isRead: ((map['is_read'] as num?)?.toInt() ?? 0) == 1,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

