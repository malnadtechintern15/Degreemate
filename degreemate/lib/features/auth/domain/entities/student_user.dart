class StudentUser {
  const StudentUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.rollNumber,
    required this.courseId,
    required this.semesterId,
    required this.createdAt,
  });

  final int id;
  final String fullName;
  final String email;
  final String rollNumber;
  final int courseId;
  final int semesterId;
  final DateTime createdAt;

  StudentUser copyWith({
    int? id,
    String? fullName,
    String? email,
    String? rollNumber,
    int? courseId,
    int? semesterId,
    DateTime? createdAt,
  }) {
    return StudentUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      rollNumber: rollNumber ?? this.rollNumber,
      courseId: courseId ?? this.courseId,
      semesterId: semesterId ?? this.semesterId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

