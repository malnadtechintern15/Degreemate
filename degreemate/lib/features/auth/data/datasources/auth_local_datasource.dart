import '../../../../core/database/app_database.dart';
import '../../../../core/database/seed_data.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/services/local_storage_service.dart';
import '../models/student_user_model.dart';

class AuthLocalDataSource {
  const AuthLocalDataSource(this._db, this._storage);

  final AppDatabase _db;
  final LocalStorageService _storage;

  Future<StudentUserModel?> getCurrentUser() async {
    final userId = _storage.activeUserId;
    if (userId != null) {
      final db = await _db.database;
      final rows = await db.query(
        'users',
        where: 'id = ?',
        whereArgs: [userId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return StudentUserModel.fromMap(rows.first);
      }
    }

    final savedName = _storage.savedStudentName;
    final savedCourse = _storage.savedCourseName;
    if (savedName != null &&
        savedName.trim().isNotEmpty &&
        savedCourse != null &&
        savedCourse.trim().isNotEmpty) {
      return enterAsStudent(studentName: savedName, courseName: savedCourse);
    }

    await _storage.setActiveUserId(null);
    return null;
  }

  Future<StudentUserModel> enterAsStudent({
    required String studentName,
    required String courseName,
  }) async {
    final db = await _db.database;

    // Normalize common abbreviations like B.Com -> BCOM, B.Sc -> BSC
    final normalizedInput = courseName
        .replaceAll('.', '')
        .replaceAll(' ', '')
        .toUpperCase();

    final courseRows = await db.query(
      'courses',
      where:
          "REPLACE(REPLACE(UPPER(course_code), '.', ''), ' ', '') = ? OR LOWER(course_name) = ?",
      whereArgs: [normalizedInput, courseName.toLowerCase()],
      limit: 1,
    );

    int courseId;
    String courseCode;
    if (courseRows.isNotEmpty) {
      courseId = (courseRows.first['id'] as num).toInt();
      courseCode = courseRows.first['course_code'] as String;
    } else {
      final safeCode = normalizedInput.length > 10
          ? normalizedInput.substring(0, 10)
          : normalizedInput;
      courseCode = safeCode.isEmpty ? 'COURSE' : safeCode;
      courseId = await db.insert('courses', {
        'course_code': courseCode,
        'course_name': courseName,
        'description': 'Custom degree course added by student.',
        'duration_years': 3,
        'total_semesters': 6,
      });
      await db.insert('semesters', {
        'course_id': courseId,
        'semester_number': 1,
        'semester_name': 'Semester 1',
        'description': '$courseName - Semester 1',
      });
    }

    final semRows = await db.query(
      'semesters',
      where: 'course_id = ?',
      whereArgs: [courseId],
      orderBy: 'semester_number ASC',
      limit: 1,
    );
    final semesterId =
        semRows.isNotEmpty ? (semRows.first['id'] as num).toInt() : 1;

    final slug = studentName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.|\.$'), '');
    final localEmail =
        '${slug.isEmpty ? 'student' : slug}@degreemate.local';
    final rollNumber = '$courseCode-${DateTime.now().year}';

    final existingUsers = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [localEmail],
      limit: 1,
    );

    int userId;
    if (existingUsers.isNotEmpty) {
      userId = (existingUsers.first['id'] as num).toInt();
      await db.update(
        'users',
        {
          'full_name': studentName,
          'roll_number': rollNumber,
          'course_id': courseId,
          'semester_id': semesterId,
        },
        where: 'id = ?',
        whereArgs: [userId],
      );
    } else {
      userId = await db.insert('users', {
        'full_name': studentName,
        'email': localEmail,
        'roll_number': rollNumber,
        'course_id': courseId,
        'semester_id': semesterId,
        'password_hash': hashPassword('offline_student'),
        'created_at': DateTime.now().toIso8601String(),
      });
    }

    await _storage.setActiveUserId(userId);
    await _storage.setSavedStudentName(studentName);
    await _storage.setSavedCourseName(courseName);
    await _storage.setOnboardingDone(true);
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    return StudentUserModel.fromMap(rows.first);
  }

  Future<StudentUserModel> login({
    required String email,
    required String password,
  }) async {
    final db = await _db.database;
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [email.toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('No local account found with that email.');
    }
    final userMap = rows.first;
    final storedHash = userMap['password_hash'] as String;
    if (storedHash != hashPassword(password)) {
      throw const AuthException('Incorrect password. Please try again.');
    }
    final user = StudentUserModel.fromMap(userMap);
    await _storage.setActiveUserId(user.id);
    return user;
  }

  Future<StudentUserModel> register({
    required String fullName,
    required String email,
    required String rollNumber,
    required int courseId,
    required int semesterId,
    required String password,
  }) async {
    final db = await _db.database;
    final existing = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [email.toLowerCase()],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const AuthException('An account with this email already exists locally.');
    }

    final now = DateTime.now().toIso8601String();
    final id = await db.insert('users', {
      'full_name': fullName,
      'email': email,
      'roll_number': rollNumber,
      'course_id': courseId,
      'semester_id': semesterId,
      'password_hash': hashPassword(password),
      'created_at': now,
    });
    await _storage.setActiveUserId(id);

    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return StudentUserModel.fromMap(rows.first);
  }

  Future<void> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    final db = await _db.database;
    final updated = await db.update(
      'users',
      {'password_hash': hashPassword(newPassword)},
      where: 'LOWER(email) = ?',
      whereArgs: [email.toLowerCase()],
    );
    if (updated == 0) {
      throw const NotFoundException('No account found with that email address.');
    }
  }

  Future<StudentUserModel> updateProfile({
    required int userId,
    required String fullName,
    required String rollNumber,
    required int courseId,
    required int semesterId,
  }) async {
    final db = await _db.database;
    await db.update(
      'users',
      {
        'full_name': fullName,
        'roll_number': rollNumber,
        'course_id': courseId,
        'semester_id': semesterId,
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
    final rows = await db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) {
      throw const NotFoundException('Student profile not found.');
    }
    await _storage.setSavedStudentName(fullName);
    return StudentUserModel.fromMap(rows.first);
  }

  Future<void> logout() async {
    await _storage.clearSessionData();
  }
}

