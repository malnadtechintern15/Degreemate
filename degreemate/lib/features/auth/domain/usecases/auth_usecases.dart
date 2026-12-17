import '../../../../core/errors/app_exception.dart';
import '../entities/student_user.dart';
import '../repositories/auth_repository.dart';

class AuthUseCases {
  const AuthUseCases(this._repository);

  final AuthRepository _repository;

  Future<StudentUser?> getCurrentUser() => _repository.getCurrentUser();

  Future<StudentUser> enterAsStudent({
    required String studentName,
    required String courseName,
  }) async {
    final trimmedName = studentName.trim();
    final trimmedCourse = courseName.trim();
    if (trimmedName.length < 2) {
      throw const ValidationException('Student name must be at least 2 characters.');
    }
    if (trimmedCourse.length < 2) {
      throw const ValidationException('Please select or enter your course name.');
    }
    return _repository.enterAsStudent(
      studentName: trimmedName,
      courseName: trimmedCourse,
    );
  }

  Future<StudentUser> login({required String email, required String password}) {
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      throw const ValidationException('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw const ValidationException('Password must be at least 6 characters.');
    }
    return _repository.login(email: trimmedEmail, password: password);
  }

  Future<StudentUser> register({
    required String fullName,
    required String email,
    required String rollNumber,
    required int courseId,
    required int semesterId,
    required String password,
  }) {
    if (fullName.trim().length < 2) {
      throw const ValidationException('Full name must be at least 2 characters.');
    }
    final trimmedEmail = email.trim().toLowerCase();
    if (!trimmedEmail.contains('@') || !trimmedEmail.contains('.')) {
      throw const ValidationException('Please enter a valid email address.');
    }
    if (rollNumber.trim().length < 3) {
      throw const ValidationException('Please enter a valid roll number.');
    }
    if (password.length < 6) {
      throw const ValidationException('Password must be at least 6 characters.');
    }
    return _repository.register(
      fullName: fullName.trim(),
      email: trimmedEmail,
      rollNumber: rollNumber.trim().toUpperCase(),
      courseId: courseId,
      semesterId: semesterId,
      password: password,
    );
  }

  Future<void> resetPassword({
    required String email,
    required String newPassword,
  }) {
    final trimmedEmail = email.trim().toLowerCase();
    if (!trimmedEmail.contains('@')) {
      throw const ValidationException('Please enter a valid registered email.');
    }
    if (newPassword.length < 6) {
      throw const ValidationException('New password must be at least 6 characters.');
    }
    return _repository.resetPassword(
      email: trimmedEmail,
      newPassword: newPassword,
    );
  }

  Future<StudentUser> updateProfile({
    required int userId,
    required String fullName,
    required String rollNumber,
    required int courseId,
    required int semesterId,
  }) {
    if (fullName.trim().length < 2) {
      throw const ValidationException('Full name cannot be empty.');
    }
    return _repository.updateProfile(
      userId: userId,
      fullName: fullName.trim(),
      rollNumber: rollNumber.trim().toUpperCase(),
      courseId: courseId,
      semesterId: semesterId,
    );
  }

  Future<void> logout() => _repository.logout();
}

