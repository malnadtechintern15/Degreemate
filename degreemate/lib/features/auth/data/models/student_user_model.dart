import '../../domain/entities/student_user.dart';

class StudentUserModel extends StudentUser {
  const StudentUserModel({
    required super.id,
    required super.fullName,
    required super.email,
    required super.rollNumber,
    required super.courseId,
    required super.semesterId,
    required super.createdAt,
  });

  factory StudentUserModel.fromMap(Map<String, Object?> map) {
    return StudentUserModel(
      id: (map['id'] as num).toInt(),
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      rollNumber: map['roll_number'] as String,
      courseId: (map['course_id'] as num).toInt(),
      semesterId: (map['semester_id'] as num).toInt(),
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

