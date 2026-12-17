class QuestionPaper {
  const QuestionPaper({
    required this.id,
    required this.courseId,
    required this.semesterId,
    required this.subjectId,
    required this.courseCode,
    required this.semesterName,
    required this.subjectCode,
    required this.subjectName,
    required this.title,
    required this.examYear,
    required this.examSession,
    required this.universityName,
    required this.sampleQuestions,
    required this.answerKeySummary,
    required this.fileSizeBytes,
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
  final int examYear;
  final String examSession;
  final String universityName;
  final String sampleQuestions;
  final String answerKeySummary;
  final int fileSizeBytes;
}

class ImportantQa {
  const ImportantQa({
    required this.id,
    required this.courseId,
    required this.semesterId,
    required this.subjectId,
    required this.courseCode,
    required this.semesterName,
    required this.subjectCode,
    required this.subjectName,
    required this.unitName,
    required this.question,
    required this.answer,
    required this.marksWeightage,
    required this.difficulty,
    required this.isFrequentlyAsked,
  });

  final int id;
  final int courseId;
  final int semesterId;
  final int subjectId;
  final String courseCode;
  final String semesterName;
  final String subjectCode;
  final String subjectName;
  final String unitName;
  final String question;
  final String answer;
  final int marksWeightage;
  final String difficulty;
  final bool isFrequentlyAsked;
}

