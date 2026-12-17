import '../entities/quiz_entities.dart';

abstract class QuizRepository {
  Future<List<Quiz>> getQuizzes({int? courseId, String query = ''});
  Future<Quiz> getQuizById(int quizId);
  Future<List<QuizQuestion>> getQuizQuestions(int quizId);
  Future<QuizResult> saveQuizResult(QuizResult result);
  Future<List<QuizResult>> getQuizHistory();
  Future<void> deleteQuizResult(int resultId);
}

