import '../../domain/entities/question_paper_entities.dart';

class QuestionPaperModel extends QuestionPaper {
  const QuestionPaperModel({
    required super.id,
    required super.courseId,
    required super.semesterId,
    required super.subjectId,
    required super.courseCode,
    required super.semesterName,
    required super.subjectCode,
    required super.subjectName,
    required super.title,
    required super.examYear,
    required super.examSession,
    required super.universityName,
    required super.sampleQuestions,
    required super.answerKeySummary,
    required super.fileSizeBytes,
  });

  factory QuestionPaperModel.fromMap(Map<String, Object?> map) {
    return QuestionPaperModel(
      id: (map['id'] as num).toInt(),
      courseId: (map['course_id'] as num).toInt(),
      semesterId: (map['semester_id'] as num).toInt(),
      subjectId: (map['subject_id'] as num).toInt(),
      courseCode: map['course_code'] as String? ?? '',
      semesterName: map['semester_name'] as String? ?? '',
      subjectCode: map['subject_code'] as String? ?? '',
      subjectName: map['subject_name'] as String? ?? '',
      title: map['title'] as String,
      examYear: (map['exam_year'] as num).toInt(),
      examSession: map['exam_session'] as String,
      universityName: map['university_name'] as String,
      sampleQuestions: map['sample_questions'] as String,
      answerKeySummary: map['answer_key_summary'] as String,
      fileSizeBytes: (map['file_size_bytes'] as num).toInt(),
    );
  }
}

class ImportantQaModel extends ImportantQa {
  const ImportantQaModel({
    required super.id,
    required super.courseId,
    required super.semesterId,
    required super.subjectId,
    required super.courseCode,
    required super.semesterName,
    required super.subjectCode,
    required super.subjectName,
    required super.unitName,
    required super.question,
    required super.answer,
    required super.marksWeightage,
    required super.difficulty,
    required super.isFrequentlyAsked,
  });

  factory ImportantQaModel.fromMap(Map<String, Object?> map) {
    return ImportantQaModel(
      id: (map['id'] as num).toInt(),
      courseId: (map['course_id'] as num).toInt(),
      semesterId: (map['semester_id'] as num).toInt(),
      subjectId: (map['subject_id'] as num).toInt(),
      courseCode: map['course_code'] as String? ?? '',
      semesterName: map['semester_name'] as String? ?? '',
      subjectCode: map['subject_code'] as String? ?? '',
      subjectName: map['subject_name'] as String? ?? '',
      unitName: map['unit_name'] as String,
      question: map['question'] as String,
      answer: map['answer'] as String,
      marksWeightage: (map['marks_weightage'] as num).toInt(),
      difficulty: map['difficulty'] as String,
      isFrequentlyAsked: ((map['is_frequently_asked'] as num?)?.toInt() ?? 0) == 1,
    );
  }
}

