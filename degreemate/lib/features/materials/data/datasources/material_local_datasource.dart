import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../models/study_material_model.dart';

class MaterialLocalDataSource {
  const MaterialLocalDataSource(this._db);

  final AppDatabase _db;

  Future<List<StudyMaterialModel>> getMaterials({
    int? courseId,
    int? semesterId,
    int? subjectId,
    String? materialType,
    String query = '',
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object>[];

    if (courseId != null && courseId > 0) {
      where.add('m.course_id = ?');
      args.add(courseId);
    }
    if (semesterId != null && semesterId > 0) {
      where.add('m.semester_id = ?');
      args.add(semesterId);
    }
    if (subjectId != null && subjectId > 0) {
      where.add('m.subject_id = ?');
      args.add(subjectId);
    }
    if (materialType != null && materialType.isNotEmpty && materialType != 'All') {
      where.add('m.material_type = ?');
      args.add(materialType);
    }
    final q = query.trim();
    if (q.isNotEmpty) {
      where.add('(m.title LIKE ? OR m.description LIKE ? OR sub.subject_name LIKE ?)');
      args.addAll(['%$q%', '%$q%', '%$q%']);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT m.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name
      FROM study_materials m
      JOIN courses c ON c.id = m.course_id
      JOIN semesters s ON s.id = m.semester_id
      JOIN subjects sub ON sub.id = m.subject_id
      $whereClause
      ORDER BY m.id DESC
    ''', args);

    return rows.map(StudyMaterialModel.fromMap).toList();
  }

  Future<StudyMaterialModel> getMaterialById(int id) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT m.*, c.course_code, s.semester_name, sub.subject_code, sub.subject_name
      FROM study_materials m
      JOIN courses c ON c.id = m.course_id
      JOIN semesters s ON s.id = m.semester_id
      JOIN subjects sub ON sub.id = m.subject_id
      WHERE m.id = ?
      LIMIT 1
    ''', [id]);

    if (rows.isEmpty) {
      throw const NotFoundException('Study material not found.');
    }
    return StudyMaterialModel.fromMap(rows.first);
  }

  Future<void> markAsRead(int id, {required bool isRead}) async {
    final db = await _db.database;
    await db.update(
      'study_materials',
      {'is_read': isRead ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

