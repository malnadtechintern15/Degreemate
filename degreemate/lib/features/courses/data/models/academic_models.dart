import '../../domain/entities/academic_entities.dart';

class CourseModel extends Course {
  const CourseModel({
    required super.id,
    required super.courseCode,
    required super.courseName,
    required super.description,
    required super.durationYears,
    required super.totalSemesters,
  });

  factory CourseModel.fromMap(Map<String, Object?> map) {
    return CourseModel(
      id: (map['id'] as num).toInt(),
      courseCode: map['course_code'] as String,
      courseName: map['course_name'] as String,
      description: map['description'] as String,
      durationYears: (map['duration_years'] as num).toInt(),
      totalSemesters: (map['total_semesters'] as num).toInt(),
    );
  }
}

class SemesterModel extends Semester {
  const SemesterModel({
    required super.id,
    required super.courseId,
    required super.semesterNumber,
    required super.semesterName,
    required super.description,
  });

  factory SemesterModel.fromMap(Map<String, Object?> map) {
    return SemesterModel(
      id: (map['id'] as num).toInt(),
      courseId: (map['course_id'] as num).toInt(),
      semesterNumber: (map['semester_number'] as num).toInt(),
      semesterName: map['semester_name'] as String,
      description: map['description'] as String,
    );
  }
}

class SubjectModel extends Subject {
  const SubjectModel({
    required super.id,
    required super.courseId,
    required super.semesterId,
    required super.subjectCode,
    required super.subjectName,
    required super.credits,
    required super.description,
  });

  factory SubjectModel.fromMap(Map<String, Object?> map) {
    return SubjectModel(
      id: (map['id'] as num).toInt(),
      courseId: (map['course_id'] as num).toInt(),
      semesterId: (map['semester_id'] as num).toInt(),
      subjectCode: map['subject_code'] as String,
      subjectName: map['subject_name'] as String,
      credits: (map['credits'] as num).toInt(),
      description: map['description'] as String,
    );
  }
}

