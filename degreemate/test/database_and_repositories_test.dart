import 'dart:io';
import 'package:degreemate/core/database/app_database.dart';
import 'package:degreemate/core/errors/app_exception.dart';
import 'package:degreemate/core/services/local_storage_service.dart';
import 'package:degreemate/core/services/pdf_file_service.dart';
import 'package:degreemate/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:degreemate/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:degreemate/features/auth/domain/usecases/auth_usecases.dart';
import 'package:degreemate/features/courses/data/datasources/course_local_datasource.dart';
import 'package:degreemate/features/courses/data/repositories/course_repository_impl.dart';
import 'package:degreemate/features/library/data/datasources/library_local_datasource.dart';
import 'package:degreemate/features/library/data/repositories/library_repository_impl.dart';
import 'package:degreemate/features/materials/data/datasources/material_local_datasource.dart';
import 'package:degreemate/features/materials/data/repositories/material_repository_impl.dart';
import 'package:degreemate/features/notes/data/datasources/note_local_datasource.dart';
import 'package:degreemate/features/notes/data/repositories/note_repository_impl.dart';
import 'package:degreemate/features/notes/domain/usecases/note_usecases.dart';
import 'package:degreemate/features/progress/data/datasources/progress_local_datasource.dart';
import 'package:degreemate/features/progress/data/repositories/progress_repository_impl.dart';
import 'package:degreemate/features/quiz/data/datasources/quiz_local_datasource.dart';
import 'package:degreemate/features/quiz/data/repositories/quiz_repository_impl.dart';
import 'package:degreemate/features/quiz/domain/usecases/evaluate_quiz_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late Directory tempDir;
  late LocalStorageService storageService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storageService = LocalStorageService(prefs);
    appDb = AppDatabase.forTesting(factory: databaseFactoryFfi);
    await appDb.database;
    tempDir = await Directory.systemTemp.createTemp('degreemate_test_');
  });

  tearDown(() async {
    await appDb.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Seeded academic catalog contains 5 courses and 6 semesters per course', () async {
    final repo = CourseRepositoryImpl(CourseLocalDataSource(appDb));
    final courses = await repo.getCourses();
    expect(courses.length, 5);
    expect(courses.map((c) => c.courseCode), containsAll(['BCA', 'BCOM', 'BBA', 'BA', 'BSC']));

    final bcaSemesters = await repo.getSemestersByCourse(1);
    expect(bcaSemesters.length, 6);

    final subjects = await repo.getSubjects(courseId: 1, semesterId: 1);
    expect(subjects.first.subjectCode, 'BCA101');
  });

  test('Auth use cases handle login, registration, and validation', () async {
    final authRepo = AuthRepositoryImpl(AuthLocalDataSource(appDb, storageService));
    final useCases = AuthUseCases(authRepo);

    final demoUser = await useCases.login(
      email: 'student@degreemate.edu',
      password: 'Student@123',
    );
    expect(demoUser.fullName, 'Aarav Patel');

    final registered = await useCases.register(
      fullName: 'Priya Nair',
      email: 'priya@student.edu',
      rollNumber: 'BCA2026099',
      courseId: 1,
      semesterId: 2,
      password: 'Password123',
    );
    expect(registered.rollNumber, 'BCA2026099');

    await expectLater(
      useCases.login(email: 'priya@student.edu', password: 'WrongPassword'),
      throwsA(isA<AuthException>()),
    );

    final bcomStudent = await useCases.enterAsStudent(
      studentName: 'Rohan Verma',
      courseName: 'B.Com',
    );
    expect(bcomStudent.fullName, 'Rohan Verma');
    expect(bcomStudent.courseId, 2);

    final customCourseStudent = await useCases.enterAsStudent(
      studentName: 'Ananya Rao',
      courseName: 'MCA',
    );
    expect(customCourseStudent.fullName, 'Ananya Rao');
    expect(customCourseStudent.courseId, greaterThan(5));

    await expectLater(
      useCases.enterAsStudent(studentName: ' ', courseName: 'BCA'),
      throwsA(isA<ValidationException>()),
    );

    // Verify persistent session survives simulated restart
    final restored = await useCases.getCurrentUser();
    expect(restored, isNotNull);
    expect(restored!.fullName, 'Ananya Rao');
    expect(storageService.savedStudentName, 'Ananya Rao');
    expect(storageService.savedCourseName, 'MCA');

    // Explicit logout clears persisted student details and last route
    await storageService.setLastRoute('/notes');
    await useCases.logout();
    expect(await useCases.getCurrentUser(), isNull);
    expect(storageService.savedStudentName, isNull);
    expect(storageService.savedCourseName, isNull);
    expect(storageService.lastRoute, isNull);
  });

  test('Personal notes CRUD, search, and pin persistence work offline', () async {
    final noteRepo = NoteRepositoryImpl(NoteLocalDataSource(appDb));
    final noteUseCases = NoteUseCases(noteRepo);

    await expectLater(
      noteUseCases.saveNote(
        title: '   ',
        content: 'Valid content',
        tags: const [],
        category: 'General',
        colorHex: '#CCFBF1',
      ),
      throwsA(isA<ValidationException>()),
    );

    final created = await noteUseCases.saveNote(
      title: 'Binary Search Tree Notes',
      content: 'Inorder traversal yields sorted keys.',
      tags: ['DSA', 'Trees'],
      category: 'Programming',
      colorHex: '#E0F2FE',
      isPinned: true,
    );
    expect(created.id, greaterThan(0));
    expect(created.isPinned, isTrue);

    final filtered = await noteUseCases.getNotes(query: 'Binary Search');
    expect(filtered.length, 1);
    expect(filtered.first.tags, containsAll(['DSA', 'Trees']));

    await noteUseCases.deleteNote(created.id);
    final afterDelete = await noteUseCases.getNotes(query: 'Binary Search');
    expect(afterDelete, isEmpty);
  });

  test('Quiz evaluation calculates score, pass status, and persists history', () async {
    final quizRepo = QuizRepositoryImpl(QuizLocalDataSource(appDb));
    final evaluate = EvaluateQuizUseCase(quizRepo);

    final quiz = await quizRepo.getQuizById(1);
    final questions = await quizRepo.getQuizQuestions(1);
    expect(questions.length, 5);

    final selected = {
      for (final q in questions) q.id: q.correctOption,
    };

    final result = await evaluate.execute(
      quiz: quiz,
      questions: questions,
      selectedAnswers: selected,
      timeTakenSeconds: 95,
    );

    expect(result.score, result.totalMarks);
    expect(result.percentage, 100.0);
    expect(result.status, 'Passed');

    final history = await quizRepo.getQuizHistory();
    expect(history.length, 1);
    expect(history.first.quizId, 1);
  });

  test('Offline PDF download creates valid PDF file and removes cleanly', () async {
    final pdfService = PdfFileService(baseDirProvider: () async => tempDir);
    final libraryRepo = LibraryRepositoryImpl(
      LibraryLocalDataSource(appDb, pdfService),
    );
    final materialRepo = MaterialRepositoryImpl(MaterialLocalDataSource(appDb));
    final material = await materialRepo.getMaterialById(1);

    final dl = await libraryRepo.saveOfflineDownload(
      itemType: 'material',
      itemId: material.id,
      title: material.title,
      subtitle: '${material.courseCode} • ${material.subjectName}',
      bodyContent: material.contentSummary,
    );

    final file = File(dl.localPath);
    expect(await file.exists(), isTrue);
    final bytes = await file.readAsBytes();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');

    await libraryRepo.removeDownload(dl);
    expect(await file.exists(), isFalse);
  });

  test('Study progress summary aggregates read materials and quiz attempts', () async {
    final materialRepo = MaterialRepositoryImpl(MaterialLocalDataSource(appDb));
    await materialRepo.markAsRead(1, isRead: true);

    final progressRepo = ProgressRepositoryImpl(ProgressLocalDataSource(appDb));
    final summary = await progressRepo.getProgressSummary();
    expect(summary.materialsRead, 1);
    expect(summary.totalMaterials, greaterThanOrEqualTo(7));
    expect(summary.unreadNotificationsCount, greaterThanOrEqualTo(2));
  });
}

