import '../entities/study_material.dart';

abstract class MaterialRepository {
  Future<List<StudyMaterial>> getMaterials({
    int? courseId,
    int? semesterId,
    int? subjectId,
    String? materialType,
    String query = '',
  });

  Future<StudyMaterial> getMaterialById(int id);
  Future<void> markAsRead(int id, {required bool isRead});
}

