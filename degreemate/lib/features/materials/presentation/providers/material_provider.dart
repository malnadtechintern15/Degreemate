import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/material_local_datasource.dart';
import '../../data/repositories/material_repository_impl.dart';
import '../../domain/entities/study_material.dart';
import '../../domain/repositories/material_repository.dart';

final materialLocalDataSourceProvider = Provider<MaterialLocalDataSource>((ref) {
  return MaterialLocalDataSource(ref.watch(appDatabaseProvider));
});

final materialRepositoryProvider = Provider<MaterialRepository>((ref) {
  return MaterialRepositoryImpl(ref.watch(materialLocalDataSourceProvider));
});

typedef MaterialFilterArgs = ({
  int? courseId,
  int? semesterId,
  int? subjectId,
  String? materialType,
  String query,
});

final materialsProvider =
    FutureProvider.family<List<StudyMaterial>, MaterialFilterArgs>((ref, args) async {
  return ref.watch(materialRepositoryProvider).getMaterials(
        courseId: args.courseId,
        semesterId: args.semesterId,
        subjectId: args.subjectId,
        materialType: args.materialType,
        query: args.query,
      );
});

final materialDetailProvider =
    FutureProvider.family<StudyMaterial, int>((ref, id) async {
  return ref.watch(materialRepositoryProvider).getMaterialById(id);
});

