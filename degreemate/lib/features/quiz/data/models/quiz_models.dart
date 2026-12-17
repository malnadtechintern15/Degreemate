import 'dart:convert';
import '../../domain/entities/quiz_entities.dart';

class QuizModel extends Quiz {
  const QuizModel({
    required super.id,
    required super.courseId,
    required super.semesterId,
    required super.subjectId,
    required super.courseCode,
    required super.semesterName,
    required super.subjectCode,
    required super.subjectName,
    required super.title,
    required super.description,
    required super.durationMinutes,
    required super.totalMarks,
    required super.passingMarks,
    required super.difficulty,
    required super.questionCount,
  });

  factory QuizModel.fromMap(Map<String, Object?> map) {
    return QuizModel(
      id: (map['id'] as num).toInt(),
      courseId: (map['course_id'] as num).toInt(),
      semesterId: (map['semester_id'] as num).toInt(),
      subjectId: (map['subject_id'] as num).toInt(),
      courseCode: map['course_code'] as String? ?? '',
      semesterName: map['semester_name'] as String? ?? '',
      subjectCode: map['subject_code'] as String? ?? '',
      subjectName: map['subject_name'] as String? ?? '',
      title: map['title'] as String,
      description: map['description'] as String,
      durationMinutes: (map['duration_minutes'] as num).toInt(),
      totalMarks: (map['total_marks'] as num).toInt(),
      passingMarks: (map['passing_marks'] as num).toInt(),
      difficulty: map['difficulty'] as String,
      questionCount: (map['question_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class QuizQuestionModel extends QuizQuestion {
  const QuizQuestionModel({
    required super.id,
    required super.quizId,
    required super.questionText,
    required super.optionA,
    required super.optionB,
    required super.optionC,
    required super.optionD,
    required super.correctOption,
    required super.explanation,
    required super.marks,
    required super.questionOrder,
  });

  factory QuizQuestionModel.fromMap(Map<String, Object?> map) {
    return QuizQuestionModel(
      id: (map['id'] as num).toInt(),
      quizId: (map['quiz_id'] as num).toInt(),
      questionText: map['question_text'] as String,
      optionA: map['option_a'] as String,
      optionB: map['option_b'] as String,
      optionC: map['option_c'] as String,
      optionD: map['option_d'] as String,
      correctOption: map['correct_option'] as String,
      explanation: map['explanation'] as String,
      marks: (map['marks'] as num).toInt(),
      questionOrder: (map['question_order'] as num).toInt(),
    );
  }
}

class QuizResultModel extends QuizResult {
  const QuizResultModel({
    required super.id,
    required super.quizId,
    required super.quizTitle,
    required super.totalQuestions,
    required super.correctAnswers,
    required super.wrongAnswers,
    required super.score,
    required super.totalMarks,
    required super.percentage,
    required super.timeTakenSeconds,
    required super.status,
    required super.selectedAnswers,
    required super.attemptedAt,
  });

  factory QuizResultModel.fromMap(Map<String, Object?> map) {
    final rawJson = map['answers_json'] as String? ?? '{}';
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final answers = <int, String>{};
    decoded.forEach((key, value) {
      final parsedKey = int.tryParse(key);
      if (parsedKey != null && value is String) {
        answers[parsedKey] = value;
      }
    });

    return QuizResultModel(
      id: (map['id'] as num).toInt(),
      quizId: (map['quiz_id'] as num).toInt(),
      quizTitle: map['quiz_title'] as String,
      totalQuestions: (map['total_questions'] as num).toInt(),
      correctAnswers: (map['correct_answers'] as num).toInt(),
      wrongAnswers: (map['wrong_answers'] as num).toInt(),
      score: (map['score'] as num).toInt(),
      totalMarks: (map['total_marks'] as num).toInt(),
      percentage: (map['percentage'] as num).toDouble(),
      timeTakenSeconds: (map['time_taken_seconds'] as num).toInt(),
      status: map['status'] as String,
      selectedAnswers: answers,
      attemptedAt:
          DateTime.tryParse(map['attempted_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

