import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/quiz_entities.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../datasources/quiz_local_datasource.dart';

class QuizRepositoryImpl implements QuizRepository {
  const QuizRepositoryImpl(this._dataSource);

  final QuizLocalDataSource _dataSource;

  @override
  Future<List<Quiz>> getQuizzes({int? courseId, String query = ''}) async {
    try {
      return await _dataSource.getQuizzes(courseId: courseId, query: query);
    } catch (e) {
      throw DatabaseException('Failed to fetch quizzes.', e);
    }
  }

  @override
  Future<Quiz> getQuizById(int quizId) async {
    try {
      return await _dataSource.getQuizById(quizId);
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Failed to load quiz details.', e);
    }
  }

  @override
  Future<List<QuizQuestion>> getQuizQuestions(int quizId) async {
    try {
      return await _dataSource.getQuizQuestions(quizId);
    } catch (e) {
      throw DatabaseException('Failed to load quiz questions.', e);
    }
  }

  @override
  Future<QuizResult> saveQuizResult(QuizResult result) async {
    try {
      return await _dataSource.saveQuizResult(result);
    } catch (e) {
      throw DatabaseException('Failed to save quiz score.', e);
    }
  }

  @override
  Future<List<QuizResult>> getQuizHistory() async {
    try {
      return await _dataSource.getQuizHistory();
    } catch (e) {
      throw DatabaseException('Failed to load quiz history.', e);
    }
  }

  @override
  Future<void> deleteQuizResult(int resultId) async {
    try {
      await _dataSource.deleteQuizResult(resultId);
    } catch (e) {
      throw DatabaseException('Failed to delete quiz attempt.', e);
    }
  }
}

