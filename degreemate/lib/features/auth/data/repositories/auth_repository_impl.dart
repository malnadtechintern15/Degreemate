import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/student_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._dataSource);

  final AuthLocalDataSource _dataSource;

  @override
  Future<StudentUser?> getCurrentUser() async {
    try {
      return await _dataSource.getCurrentUser();
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Unable to load student session.', e);
    }
  }

  @override
  Future<StudentUser> enterAsStudent({
    required String studentName,
    required String courseName,
  }) async {
    try {
      return await _dataSource.enterAsStudent(
        studentName: studentName,
        courseName: courseName,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Unable to save student details locally.', e);
    }
  }

  @override
  Future<StudentUser> login({required String email, required String password}) async {
    try {
      return await _dataSource.login(email: email, password: password);
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Login failed due to local storage error.', e);
    }
  }

  @override
  Future<StudentUser> register({
    required String fullName,
    required String email,
    required String rollNumber,
    required int courseId,
    required int semesterId,
    required String password,
  }) async {
    try {
      return await _dataSource.register(
        fullName: fullName,
        email: email,
        rollNumber: rollNumber,
        courseId: courseId,
        semesterId: semesterId,
        password: password,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Registration failed due to local storage error.', e);
    }
  }

  @override
  Future<void> resetPassword({required String email, required String newPassword}) async {
    try {
      await _dataSource.resetPassword(email: email, newPassword: newPassword);
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Unable to update password.', e);
    }
  }

  @override
  Future<StudentUser> updateProfile({
    required int userId,
    required String fullName,
    required String rollNumber,
    required int courseId,
    required int semesterId,
  }) async {
    try {
      return await _dataSource.updateProfile(
        userId: userId,
        fullName: fullName,
        rollNumber: rollNumber,
        courseId: courseId,
        semesterId: semesterId,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw DatabaseException('Unable to update student profile.', e);
    }
  }

  @override
  Future<void> logout() => _dataSource.logout();
}

