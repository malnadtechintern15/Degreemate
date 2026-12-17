class StudyMaterial {
  const StudyMaterial({
    required this.id,
    required this.courseId,
    required this.semesterId,
    required this.subjectId,
    required this.courseCode,
    required this.semesterName,
    required this.subjectCode,
    required this.subjectName,
    required this.title,
    required this.description,
    required this.materialType,
    required this.contentSummary,
    required this.fileSizeBytes,
    required this.isRead,
    required this.createdAt,
  });

  final int id;
  final int courseId;
  final int semesterId;
  final int subjectId;
  final String courseCode;
  final String semesterName;
  final String subjectCode;
  final String subjectName;
  final String title;
  final String description;
  final String materialType;
  final String contentSummary;
  final int fileSizeBytes;
  final bool isRead;
  final DateTime createdAt;
}

