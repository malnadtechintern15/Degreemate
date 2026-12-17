import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/quiz_local_datasource.dart';
import '../../data/repositories/quiz_repository_impl.dart';
import '../../domain/entities/quiz_entities.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../../domain/usecases/evaluate_quiz_usecase.dart';

final quizLocalDataSourceProvider = Provider<QuizLocalDataSource>((ref) {
  return QuizLocalDataSource(ref.watch(appDatabaseProvider));
});

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  return QuizRepositoryImpl(ref.watch(quizLocalDataSourceProvider));
});

final evaluateQuizUseCaseProvider = Provider<EvaluateQuizUseCase>((ref) {
  return EvaluateQuizUseCase(ref.watch(quizRepositoryProvider));
});

typedef QuizFilterArgs = ({int? courseId, String query});

final quizzesProvider =
    FutureProvider.family<List<Quiz>, QuizFilterArgs>((ref, args) async {
  return ref
      .watch(quizRepositoryProvider)
      .getQuizzes(courseId: args.courseId, query: args.query);
});

final quizDetailProvider = FutureProvider.family<Quiz, int>((ref, quizId) async {
  return ref.watch(quizRepositoryProvider).getQuizById(quizId);
});

final quizQuestionsProvider =
    FutureProvider.family<List<QuizQuestion>, int>((ref, quizId) async {
  return ref.watch(quizRepositoryProvider).getQuizQuestions(quizId);
});

final quizHistoryProvider = FutureProvider<List<QuizResult>>((ref) async {
  return ref.watch(quizRepositoryProvider).getQuizHistory();
});

