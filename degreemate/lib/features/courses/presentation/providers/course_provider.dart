import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/course_local_datasource.dart';
import '../../data/repositories/course_repository_impl.dart';
import '../../domain/entities/academic_entities.dart';
import '../../domain/repositories/course_repository.dart';

final courseLocalDataSourceProvider = Provider<CourseLocalDataSource>((ref) {
  return CourseLocalDataSource(ref.watch(appDatabaseProvider));
});

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  return CourseRepositoryImpl(ref.watch(courseLocalDataSourceProvider));
});

final courseSearchQueryProvider = StateProvider<String>((ref) => '');

final coursesProvider = FutureProvider<List<Course>>((ref) async {
  final query = ref.watch(courseSearchQueryProvider);
  return ref.watch(courseRepositoryProvider).getCourses(query: query);
});

final semestersByCourseProvider =
    FutureProvider.family<List<Semester>, int>((ref, courseId) async {
  return ref.watch(courseRepositoryProvider).getSemestersByCourse(courseId);
});

typedef SubjectQueryArgs = ({int courseId, int semesterId, String query});

final subjectsProvider =
    FutureProvider.family<List<Subject>, SubjectQueryArgs>((ref, args) async {
  return ref.watch(courseRepositoryProvider).getSubjects(
        courseId: args.courseId,
        semesterId: args.semesterId,
        query: args.query,
      );
});

