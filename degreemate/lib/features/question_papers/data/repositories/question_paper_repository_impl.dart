import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/question_paper_entities.dart';
import '../../domain/repositories/question_paper_repository.dart';
import '../datasources/question_paper_local_datasource.dart';

class QuestionPaperRepositoryImpl implements QuestionPaperRepository {
  const QuestionPaperRepositoryImpl(this._dataSource);

  final QuestionPaperLocalDataSource _dataSource;

  @override
  Future<List<QuestionPaper>> getQuestionPapers({
    int? courseId,
    int? semesterId,
    int? subjectId,
    int? examYear,
    String query = '',
  }) async {
    try {
      return await _dataSource.getQuestionPapers(
        courseId: courseId,
        semesterId: semesterId,
        subjectId: subjectId,
        examYear: examYear,
        query: query,
      );
    } catch (e) {
      throw DatabaseException('Failed to load question papers.', e);
    }
  }

  @override
  Future<List<ImportantQa>> getImportantQas({
    int? courseId,
    int? semesterId,
    int? subjectId,
    String? difficulty,
    String query = '',
  }) async {
    try {
      return await _dataSource.getImportantQas(
        courseId: courseId,
        semesterId: semesterId,
        subjectId: subjectId,
        difficulty: difficulty,
        query: query,
      );
    } catch (e) {
      throw DatabaseException('Failed to load important questions.', e);
    }
  }
}

