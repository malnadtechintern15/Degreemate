import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/progress_local_datasource.dart';
import '../../data/repositories/progress_repository_impl.dart';
import '../../domain/entities/progress_entities.dart';
import '../../domain/repositories/progress_repository.dart';

final progressLocalDataSourceProvider =
    Provider<ProgressLocalDataSource>((ref) {
  return ProgressLocalDataSource(ref.watch(appDatabaseProvider));
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepositoryImpl(ref.watch(progressLocalDataSourceProvider));
});

final progressSummaryProvider = FutureProvider<StudyProgressSummary>((ref) async {
  return ref.watch(progressRepositoryProvider).getProgressSummary();
});

final notificationsProvider =
    FutureProvider<List<StudyNotification>>((ref) async {
  return ref.watch(progressRepositoryProvider).getNotifications();
});

