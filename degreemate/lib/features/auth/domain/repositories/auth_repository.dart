import '../entities/student_user.dart';

abstract class AuthRepository {
  Future<StudentUser?> getCurrentUser();
  Future<StudentUser> enterAsStudent({
    required String studentName,
    required String courseName,
  });
  Future<StudentUser> login({required String email, required String password});
  Future<StudentUser> register({
    required String fullName,
    required String email,
    required String rollNumber,
    required int courseId,
    required int semesterId,
    required String password,
  });
  Future<void> resetPassword({required String email, required String newPassword});
  Future<StudentUser> updateProfile({
    required int userId,
    required String fullName,
    required String rollNumber,
    required int courseId,
    required int semesterId,
  });
  Future<void> logout();
}

