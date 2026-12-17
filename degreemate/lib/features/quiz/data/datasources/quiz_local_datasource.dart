import 'dart:convert';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/quiz_entities.dart';
import '../models/quiz_models.dart';

class QuizLocalDataSource {
  const QuizLocalDataSource(this._db);

  final AppDatabase _db;

  Future<List<QuizModel>> getQuizzes({int? courseId, String query = ''}) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object>[];

    if (courseId != null && courseId > 0) {
      where.add('q.course_id = ?');
      args.add(courseId);
    }
    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(q.title LIKE ? OR q.description LIKE ? OR sub.subject_name LIKE ?)');
      args.addAll(['%$q%', '%$q%', '%$q%']);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT q.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name,
             (SELECT COUNT(*) FROM quiz_questions qq WHERE qq.quiz_id = q.id) AS question_count
      FROM quizzes q
      JOIN courses c ON c.id = q.course_id
      JOIN semesters s ON s.id = q.semester_id
      JOIN subjects sub ON sub.id = q.subject_id
      $whereClause
      ORDER BY q.id ASC
    ''', args);

    return rows.map(QuizModel.fromMap).toList();
  }

  Future<QuizModel> getQuizById(int quizId) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT q.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name,
             (SELECT COUNT(*) FROM quiz_questions qq WHERE qq.quiz_id = q.id) AS question_count
      FROM quizzes q
      JOIN courses c ON c.id = q.course_id
      JOIN semesters s ON s.id = q.semester_id
      JOIN subjects sub ON sub.id = q.subject_id
      WHERE q.id = ?
      LIMIT 1
    ''', [quizId]);
    if (rows.isEmpty) {
      throw const NotFoundException('Quiz not found.');
    }
    return QuizModel.fromMap(rows.first);
  }

  Future<List<QuizQuestionModel>> getQuizQuestions(int quizId) async {
    final db = await _db.database;
    final rows = await db.query(
      'quiz_questions',
      where: 'quiz_id = ?',
      whereArgs: [quizId],
      orderBy: 'question_order ASC, id ASC',
    );
    return rows.map(QuizQuestionModel.fromMap).toList();
  }

  Future<QuizResultModel> saveQuizResult(QuizResult result) async {
    final db = await _db.database;
    final encodedAnswers = jsonEncode(
      result.selectedAnswers.map((k, v) => MapEntry(k.toString(), v)),
    );

    final id = await db.insert('quiz_results', {
      'quiz_id': result.quizId,
      'quiz_title': result.quizTitle,
      'total_questions': result.totalQuestions,
      'correct_answers': result.correctAnswers,
      'wrong_answers': result.wrongAnswers,
      'score': result.score,
      'total_marks': result.totalMarks,
      'percentage': result.percentage,
      'time_taken_seconds': result.timeTakenSeconds,
      'status': result.status,
      'answers_json': encodedAnswers,
      'attempted_at': result.attemptedAt.toIso8601String(),
    });

    final rows = await db.query('quiz_results', where: 'id = ?', whereArgs: [id], limit: 1);
    return QuizResultModel.fromMap(rows.first);
  }

  Future<List<QuizResultModel>> getQuizHistory() async {
    final db = await _db.database;
    final rows = await db.query(
      'quiz_results',
      orderBy: 'attempted_at DESC, id DESC',
    );
    return rows.map(QuizResultModel.fromMap).toList();
  }

  Future<void> deleteQuizResult(int resultId) async {
    final db = await _db.database;
    await db.delete('quiz_results', where: 'id = ?', whereArgs: [resultId]);
  }
}

