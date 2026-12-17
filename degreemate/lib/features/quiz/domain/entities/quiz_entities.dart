class Quiz {
  const Quiz({
    required this.id,
    required this.courseId,
    required this.semesterId,
    required this.subjectId,
    required this.courseCode,
    required this.semesterName,
    required this.subjectCode,
    required this.subjectName,
    required this.title,
    required this.description,
    required this.durationMinutes,
    required this.totalMarks,
    required this.passingMarks,
    required this.difficulty,
    required this.questionCount,
  });

  final int id;
  final int courseId;
  final int semesterId;
  final int subjectId;
  final String courseCode;
  final String semesterName;
  final String subjectCode;
  final String subjectName;
  final String title;
  final String description;
  final int durationMinutes;
  final int totalMarks;
  final int passingMarks;
  final String difficulty;
  final int questionCount;
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.quizId,
    required this.questionText,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    required this.correctOption,
    required this.explanation,
    required this.marks,
    required this.questionOrder,
  });

  final int id;
  final int quizId;
  final String questionText;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final String correctOption;
  final String explanation;
  final int marks;
  final int questionOrder;

  String optionByKey(String key) => switch (key.toUpperCase()) {
        'A' => optionA,
        'B' => optionB,
        'C' => optionC,
        'D' => optionD,
        _ => '',
      };
}

class QuizResult {
  const QuizResult({
    required this.id,
    required this.quizId,
    required this.quizTitle,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.score,
    required this.totalMarks,
    required this.percentage,
    required this.timeTakenSeconds,
    required this.status,
    required this.selectedAnswers,
    required this.attemptedAt,
  });

  final int id;
  final int quizId;
  final String quizTitle;
  final int totalQuestions;
  final int correctAnswers;
  final int wrongAnswers;
  final int score;
  final int totalMarks;
  final double percentage;
  final int timeTakenSeconds;
  final String status;
  final Map<int, String> selectedAnswers;
  final DateTime attemptedAt;
}

