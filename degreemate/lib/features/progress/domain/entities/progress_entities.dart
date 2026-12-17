class StudyNotification {
  const StudyNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.notificationType,
    required this.isRead,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String message;
  final String notificationType;
  final bool isRead;
  final DateTime createdAt;
}

class StudyProgressSummary {
  const StudyProgressSummary({
    required this.totalMaterials,
    required this.materialsRead,
    required this.totalQuizzes,
    required this.quizzesAttempted,
    required this.quizzesPassed,
    required this.averageQuizScore,
    required this.personalNotesCount,
    required this.bookmarksCount,
    required this.downloadsCount,
    required this.unreadNotificationsCount,
  });

  final int totalMaterials;
  final int materialsRead;
  final int totalQuizzes;
  final int quizzesAttempted;
  final int quizzesPassed;
  final double averageQuizScore;
  final int personalNotesCount;
  final int bookmarksCount;
  final int downloadsCount;
  final int unreadNotificationsCount;

  double get materialCompletionRatio =>
      totalMaterials == 0 ? 0.0 : materialsRead / totalMaterials;
}

