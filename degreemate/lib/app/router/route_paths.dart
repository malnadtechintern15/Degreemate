class RoutePaths {
  const RoutePaths._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  static const String home = '/home';
  static const String courses = '/courses';
  static const String semesters = '/semesters/:courseId';
  static const String subjects = '/subjects/:courseId/:semesterId';

  static const String materials = '/materials';
  static const String materialDetails = '/materials/:id';
  static const String pdfViewer = '/pdf-viewer';

  static const String questionPapers = '/question-papers';
  static const String importantQuestions = '/important-questions';
  static const String answerKeys = '/answer-keys';

  static const String quizHome = '/quizzes';
  static const String quizRun = '/quiz/run/:quizId';
  static const String quizResult = '/quiz/result';
  static const String quizHistory = '/quiz/history';

  static const String bookmarks = '/bookmarks';
  static const String downloads = '/downloads';
  static const String notes = '/notes';
  static const String notifications = '/notifications';
  static const String progress = '/progress';
  static const String profile = '/profile';
  static const String settings = '/settings';
}

