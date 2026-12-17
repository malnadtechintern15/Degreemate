import '../entities/question_paper_entities.dart';

abstract class QuestionPaperRepository {
  Future<List<QuestionPaper>> getQuestionPapers({
    int? courseId,
    int? semesterId,
    int? subjectId,
    int? examYear,
    String query = '',
  });

  Future<List<ImportantQa>> getImportantQas({
    int? courseId,
    int? semesterId,
    int? subjectId,
    String? difficulty,
    String query = '',
  });
}

