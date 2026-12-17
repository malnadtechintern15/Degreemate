import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/study_material.dart';
import '../../domain/repositories/material_repository.dart';
import '../datasources/material_local_datasource.dart';

class MaterialRepositoryImpl implements MaterialRepository {
  const MaterialRepositoryImpl(this._dataSource);

  final MaterialLocalDataSource _dataSource;

  @override
  Future<List<StudyMaterial>> getMaterials({
    int? courseId,
    int? semesterId,
    int? subjectId,
    String? materialType,
    String query = '',
  }) async {
    try {
      return await _dataSource.getMaterials(
        courseId: courseId,
        semesterId: semesterId,
        subjectId: subjectId,
        materialType: materialType,
        query: query,
      );
    } catch (e) {
      throw DatabaseException('Failed to fetch study materials.', e);
    }
  }

  @override
  Future<StudyMaterial> getMaterialById(int id) async {
    try {
      return await _dataSource.getMaterialById(id);
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Failed to load study material.', e);
    }
  }

  @override
  Future<void> markAsRead(int id, {required bool isRead}) async {
    try {
      await _dataSource.markAsRead(id, isRead: isRead);
    } catch (e) {
      throw DatabaseException('Failed to update reading status.', e);
    }
  }
}

