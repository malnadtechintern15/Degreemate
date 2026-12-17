import '../entities/quiz_entities.dart';
import '../repositories/quiz_repository.dart';

class EvaluateQuizUseCase {
  const EvaluateQuizUseCase(this._repository);

  final QuizRepository _repository;

  Future<QuizResult> execute({
    required Quiz quiz,
    required List<QuizQuestion> questions,
    required Map<int, String> selectedAnswers,
    required int timeTakenSeconds,
  }) async {
    var correctCount = 0;
    var score = 0;
    var totalPossibleMarks = 0;

    for (final q in questions) {
      totalPossibleMarks += q.marks;
      final chosen = selectedAnswers[q.id];
      if (chosen != null && chosen.toUpperCase() == q.correctOption.toUpperCase()) {
        correctCount++;
        score += q.marks;
      }
    }

    final effectiveTotalMarks =
        totalPossibleMarks > 0 ? totalPossibleMarks : quiz.totalMarks;
    final wrongCount = questions.length - correctCount;
    final percentage = effectiveTotalMarks > 0
        ? double.parse(((score / effectiveTotalMarks) * 100).toStringAsFixed(1))
        : 0.0;
    final status = score >= quiz.passingMarks ? 'Passed' : 'Failed';

    final draft = QuizResult(
      id: 0,
      quizId: quiz.id,
      quizTitle: quiz.title,
      totalQuestions: questions.length,
      correctAnswers: correctCount,
      wrongAnswers: wrongCount,
      score: score,
      totalMarks: effectiveTotalMarks,
      percentage: percentage,
      timeTakenSeconds: timeTakenSeconds,
      status: status,
      selectedAnswers: Map<int, String>.from(selectedAnswers),
      attemptedAt: DateTime.now(),
    );

    return _repository.saveQuizResult(draft);
  }
}

