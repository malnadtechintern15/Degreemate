import '../../../../core/database/app_database.dart';
import '../models/question_paper_models.dart';

class QuestionPaperLocalDataSource {
  const QuestionPaperLocalDataSource(this._db);

  final AppDatabase _db;

  Future<List<QuestionPaperModel>> getQuestionPapers({
    int? courseId,
    int? semesterId,
    int? subjectId,
    int? examYear,
    String query = '',
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object>[];

    if (courseId != null && courseId > 0) {
      where.add('qp.course_id = ?');
      args.add(courseId);
    }
    if (semesterId != null && semesterId > 0) {
      where.add('qp.semester_id = ?');
      args.add(semesterId);
    }
    if (subjectId != null && subjectId > 0) {
      where.add('qp.subject_id = ?');
      args.add(subjectId);
    }
    if (examYear != null && examYear > 0) {
      where.add('qp.exam_year = ?');
      args.add(examYear);
    }
    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(qp.title LIKE ? OR qp.university_name LIKE ? OR sub.subject_name LIKE ?)');
      args.addAll(['%$q%', '%$q%', '%$q%']);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT qp.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name
      FROM question_papers qp
      JOIN courses c ON c.id = qp.course_id
      JOIN semesters s ON s.id = qp.semester_id
      JOIN subjects sub ON sub.id = qp.subject_id
      $whereClause
      ORDER BY qp.exam_year DESC, qp.id DESC
    ''', args);
    return rows.map(QuestionPaperModel.fromMap).toList();
  }

  Future<List<ImportantQaModel>> getImportantQas({
    int? courseId,
    int? semesterId,
    int? subjectId,
    String? difficulty,
    String query = '',
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object>[];

    if (courseId != null && courseId > 0) {
      where.add('qa.course_id = ?');
      args.add(courseId);
    }
    if (semesterId != null && semesterId > 0) {
      where.add('qa.semester_id = ?');
      args.add(semesterId);
    }
    if (subjectId != null && subjectId > 0) {
      where.add('qa.subject_id = ?');
      args.add(subjectId);
    }
    if (difficulty != null && difficulty.isNotEmpty && difficulty != 'All') {
      where.add('qa.difficulty = ?');
      args.add(difficulty);
    }
    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(qa.question LIKE ? OR qa.answer LIKE ? OR qa.unit_name LIKE ?)');
      args.addAll(['%$q%', '%$q%', '%$q%']);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT qa.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name
      FROM important_qa qa
      JOIN courses c ON c.id = qa.course_id
      JOIN semesters s ON s.id = qa.semester_id
      JOIN subjects sub ON sub.id = qa.subject_id
      $whereClause
      ORDER BY qa.is_frequently_asked DESC, qa.id DESC
    ''', args);
    return rows.map(ImportantQaModel.fromMap).toList();
  }
}

