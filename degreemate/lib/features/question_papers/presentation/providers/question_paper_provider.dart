import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/question_paper_local_datasource.dart';
import '../../data/repositories/question_paper_repository_impl.dart';
import '../../domain/entities/question_paper_entities.dart';
import '../../domain/repositories/question_paper_repository.dart';

final questionPaperLocalDataSourceProvider =
    Provider<QuestionPaperLocalDataSource>((ref) {
  return QuestionPaperLocalDataSource(ref.watch(appDatabaseProvider));
});

final questionPaperRepositoryProvider = Provider<QuestionPaperRepository>((ref) {
  return QuestionPaperRepositoryImpl(
      ref.watch(questionPaperLocalDataSourceProvider));
});

typedef QuestionPaperFilterArgs = ({
  int? courseId,
  int? semesterId,
  int? subjectId,
  int? examYear,
  String query,
});

final questionPapersProvider =
    FutureProvider.family<List<QuestionPaper>, QuestionPaperFilterArgs>(
        (ref, args) async {
  return ref.watch(questionPaperRepositoryProvider).getQuestionPapers(
        courseId: args.courseId,
        semesterId: args.semesterId,
        subjectId: args.subjectId,
        examYear: args.examYear,
        query: args.query,
      );
});

typedef ImportantQaFilterArgs = ({
  int? courseId,
  int? semesterId,
  int? subjectId,
  String? difficulty,
  String query,
});

final importantQasProvider =
    FutureProvider.family<List<ImportantQa>, ImportantQaFilterArgs>(
        (ref, args) async {
  return ref.watch(questionPaperRepositoryProvider).getImportantQas(
        courseId: args.courseId,
        semesterId: args.semesterId,
        subjectId: args.subjectId,
        difficulty: args.difficulty,
        query: args.query,
      );
});

