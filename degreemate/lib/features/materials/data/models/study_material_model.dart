import '../../domain/entities/study_material.dart';

class StudyMaterialModel extends StudyMaterial {
  const StudyMaterialModel({
    required super.id,
    required super.courseId,
    required super.semesterId,
    required super.subjectId,
    required super.courseCode,
    required super.semesterName,
    required super.subjectCode,
    required super.subjectName,
    required super.title,
    required super.description,
    required super.materialType,
    required super.contentSummary,
    required super.fileSizeBytes,
    required super.isRead,
    required super.createdAt,
  });

  factory StudyMaterialModel.fromMap(Map<String, Object?> map) {
    return StudyMaterialModel(
      id: (map['id'] as num).toInt(),
      courseId: (map['course_id'] as num).toInt(),
      semesterId: (map['semester_id'] as num).toInt(),
      subjectId: (map['subject_id'] as num).toInt(),
      courseCode: map['course_code'] as String? ?? '',
      semesterName: map['semester_name'] as String? ?? '',
      subjectCode: map['subject_code'] as String? ?? '',
      subjectName: map['subject_name'] as String? ?? '',
      title: map['title'] as String,
      description: map['description'] as String,
      materialType: map['material_type'] as String,
      contentSummary: map['content_summary'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
      isRead: ((map['is_read'] as num?)?.toInt() ?? 0) == 1,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

