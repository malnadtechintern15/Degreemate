class Course {
  const Course({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.description,
    required this.durationYears,
    required this.totalSemesters,
  });

  final int id;
  final String courseCode;
  final String courseName;
  final String description;
  final int durationYears;
  final int totalSemesters;
}

class Semester {
  const Semester({
    required this.id,
    required this.courseId,
    required this.semesterNumber,
    required this.semesterName,
    required this.description,
  });

  final int id;
  final int courseId;
  final int semesterNumber;
  final String semesterName;
  final String description;
}

class Subject {
  const Subject({
    required this.id,
    required this.courseId,
    required this.semesterId,
    required this.subjectCode,
    required this.subjectName,
    required this.credits,
    required this.description,
  });

  final int id;
  final int courseId;
  final int semesterId;
  final String subjectCode;
  final String subjectName;
  final int credits;
  final String description;
}

