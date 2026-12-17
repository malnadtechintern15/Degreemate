import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/academic_entities.dart';
import '../../domain/repositories/course_repository.dart';
import '../datasources/course_local_datasource.dart';

class CourseRepositoryImpl implements CourseRepository {
  const CourseRepositoryImpl(this._dataSource);

  final CourseLocalDataSource _dataSource;

  @override
  Future<List<Course>> getCourses({String query = ''}) async {
    try {
      return await _dataSource.getCourses(query: query);
    } catch (e) {
      throw DatabaseException('Failed to load courses.', e);
    }
  }

  @override
  Future<List<Semester>> getSemestersByCourse(int courseId) async {
    try {
      return await _dataSource.getSemestersByCourse(courseId);
    } catch (e) {
      throw DatabaseException('Failed to load semesters.', e);
    }
  }

  @override
  Future<List<Subject>> getSubjects({
    required int courseId,
    required int semesterId,
    String query = '',
  }) async {
    try {
      return await _dataSource.getSubjects(
        courseId: courseId,
        semesterId: semesterId,
        query: query,
      );
    } catch (e) {
      throw DatabaseException('Failed to load subjects.', e);
    }
  }
}

