import '../../../../core/database/app_database.dart';
import '../models/academic_models.dart';

class CourseLocalDataSource {
  const CourseLocalDataSource(this._db);

  final AppDatabase _db;

  Future<List<CourseModel>> getCourses({String query = ''}) async {
    final db = await _db.database;
    final trimmed = query.trim();
    final rows = trimmed.isEmpty
        ? await db.query('courses', orderBy: 'id ASC')
        : await db.query(
            'courses',
            where: 'course_code LIKE ? OR course_name LIKE ?',
            whereArgs: ['%$trimmed%', '%$trimmed%'],
            orderBy: 'id ASC',
          );
    return rows.map(CourseModel.fromMap).toList();
  }

  Future<List<SemesterModel>> getSemestersByCourse(int courseId) async {
    final db = await _db.database;
    final rows = await db.query(
      'semesters',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'semester_number ASC',
    );
    return rows.map(SemesterModel.fromMap).toList();
  }

  Future<List<SubjectModel>> getSubjects({
    required int courseId,
    required int semesterId,
    String query = '',
  }) async {
    final db = await _db.database;
    final trimmed = query.trim();
    final rows = trimmed.isEmpty
        ? await db.query(
            'subjects',
            where: 'course_id = ? AND semester_id = ?',
            whereArgs: [courseId, semesterId],
            orderBy: 'subject_code ASC',
          )
        : await db.query(
            'subjects',
            where:
                'course_id = ? AND semester_id = ? AND (subject_code LIKE ? OR subject_name LIKE ?)',
            whereArgs: [courseId, semesterId, '%$trimmed%', '%$trimmed%'],
            orderBy: 'subject_code ASC',
          );
    return rows.map(SubjectModel.fromMap).toList();
  }
}

