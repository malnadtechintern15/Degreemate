import '../entities/academic_entities.dart';

abstract class CourseRepository {
  Future<List<Course>> getCourses({String query = ''});
  Future<List<Semester>> getSemestersByCourse(int courseId);
  Future<List<Subject>> getSubjects({
    required int courseId,
    required int semesterId,
    String query = '',
  });
}

