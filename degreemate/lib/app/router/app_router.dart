import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/core_providers.dart';
import '../../core/widgets/main_shell_scaffold.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/profile_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/settings_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/courses/domain/entities/academic_entities.dart';
import '../../features/courses/presentation/screens/course_screen.dart';
import '../../features/courses/presentation/screens/home_screen.dart';
import '../../features/courses/presentation/screens/semester_screen.dart';
import '../../features/courses/presentation/screens/subject_screen.dart';
import '../../features/library/presentation/screens/bookmarks_screen.dart';
import '../../features/library/presentation/screens/downloads_screen.dart';
import '../../features/materials/presentation/screens/material_details_screen.dart';
import '../../features/materials/presentation/screens/materials_screen.dart';
import '../../features/materials/presentation/screens/pdf_viewer_screen.dart';
import '../../features/notes/presentation/screens/personal_notes_screen.dart';
import '../../features/progress/presentation/screens/notifications_screen.dart';
import '../../features/progress/presentation/screens/progress_screen.dart';
import '../../features/question_papers/presentation/screens/answer_keys_screen.dart';
import '../../features/question_papers/presentation/screens/important_questions_screen.dart';
import '../../features/question_papers/presentation/screens/question_papers_screen.dart';
import '../../features/quiz/presentation/screens/quiz_history_screen.dart';
import '../../features/quiz/presentation/screens/quiz_home_screen.dart';
import '../../features/quiz/presentation/screens/quiz_result_screen.dart';
import '../../features/quiz/presentation/screens/quiz_screen.dart';
import 'route_names.dart';
import 'route_paths.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

const _nonRestorablePaths = <String>{
  RoutePaths.splash,
  RoutePaths.onboarding,
  RoutePaths.login,
  RoutePaths.register,
  RoutePaths.forgotPassword,
  RoutePaths.pdfViewer,
  RoutePaths.quizResult,
};

final appRouterProvider = Provider<GoRouter>((ref) {
  final storage = ref.read(localStorageServiceProvider);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        name: RouteNames.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        name: RouteNames.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.courses,
                name: RouteNames.courses,
                builder: (_, _) => const CourseScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.quizHome,
                name: RouteNames.quizHome,
                builder: (_, _) => const QuizHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.notes,
                name: RouteNames.notes,
                builder: (_, _) => const PersonalNotesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                name: RouteNames.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.semesters,
        name: RouteNames.semesters,
        builder: (_, state) {
          final courseId =
              int.tryParse(state.pathParameters['courseId'] ?? '1') ?? 1;
          final course = state.extra is Course ? state.extra as Course : null;
          return _BackToHomeGuard(
            child: SemesterScreen(courseId: courseId, course: course),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.subjects,
        name: RouteNames.subjects,
        builder: (_, state) {
          final courseId =
              int.tryParse(state.pathParameters['courseId'] ?? '1') ?? 1;
          final semesterId =
              int.tryParse(state.pathParameters['semesterId'] ?? '1') ?? 1;
          final semester =
              state.extra is Semester ? state.extra as Semester : null;
          return _BackToHomeGuard(
            child: SubjectScreen(
              courseId: courseId,
              semesterId: semesterId,
              semester: semester,
            ),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.materials,
        name: RouteNames.materials,
        builder: (_, state) => _BackToHomeGuard(
          child: MaterialsScreen(
            courseId: int.tryParse(state.uri.queryParameters['courseId'] ?? ''),
            semesterId:
                int.tryParse(state.uri.queryParameters['semesterId'] ?? ''),
            subjectId: int.tryParse(state.uri.queryParameters['subjectId'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.materialDetails,
        name: RouteNames.materialDetails,
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '1') ?? 1;
          return _BackToHomeGuard(
            child: MaterialDetailsScreen(materialId: id),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.pdfViewer,
        name: RouteNames.pdfViewer,
        builder: (_, state) {
          final args = state.extra as PdfViewerArgs;
          return _BackToHomeGuard(child: PdfViewerScreen(args: args));
        },
      ),
      GoRoute(
        path: RoutePaths.questionPapers,
        name: RouteNames.questionPapers,
        builder: (_, state) => _BackToHomeGuard(
          child: QuestionPapersScreen(
            subjectId: int.tryParse(state.uri.queryParameters['subjectId'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.importantQuestions,
        name: RouteNames.importantQuestions,
        builder: (_, state) => _BackToHomeGuard(
          child: ImportantQuestionsScreen(
            subjectId: int.tryParse(state.uri.queryParameters['subjectId'] ?? ''),
          ),
        ),
      ),
      GoRoute(
        path: RoutePaths.answerKeys,
        name: RouteNames.answerKeys,
        builder: (_, _) => const _BackToHomeGuard(child: AnswerKeysScreen()),
      ),
      GoRoute(
        path: RoutePaths.quizRun,
        name: RouteNames.quizRun,
        builder: (_, state) {
          final quizId =
              int.tryParse(state.pathParameters['quizId'] ?? '1') ?? 1;
          return _BackToHomeGuard(child: QuizScreen(quizId: quizId));
        },
      ),
      GoRoute(
        path: RoutePaths.quizResult,
        name: RouteNames.quizResult,
        builder: (_, state) {
          final args = state.extra as QuizResultScreenArgs;
          return _BackToHomeGuard(child: QuizResultScreen(args: args));
        },
      ),
      GoRoute(
        path: RoutePaths.quizHistory,
        name: RouteNames.quizHistory,
        builder: (_, _) => const _BackToHomeGuard(child: QuizHistoryScreen()),
      ),
      GoRoute(
        path: RoutePaths.bookmarks,
        name: RouteNames.bookmarks,
        builder: (_, _) => const _BackToHomeGuard(child: BookmarksScreen()),
      ),
      GoRoute(
        path: RoutePaths.downloads,
        name: RouteNames.downloads,
        builder: (_, _) => const _BackToHomeGuard(child: DownloadsScreen()),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (_, _) => const _BackToHomeGuard(child: NotificationsScreen()),
      ),
      GoRoute(
        path: RoutePaths.progress,
        name: RouteNames.progress,
        builder: (_, _) => const _BackToHomeGuard(child: ProgressScreen()),
      ),
      GoRoute(
        path: RoutePaths.settings,
        name: RouteNames.settings,
        builder: (_, _) => const _BackToHomeGuard(child: SettingsScreen()),
      ),
    ],
  );

  void persistCurrentRoute() {
    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null) return;
    final uri = router.routerDelegate.currentConfiguration.uri;
    final path = uri.path;
    if (path.isEmpty || _nonRestorablePaths.contains(path)) {
      return;
    }
    storage.setLastRoute(uri.toString());
  }

  router.routerDelegate.addListener(persistCurrentRoute);
  ref.onDispose(() {
    router.routerDelegate.removeListener(persistCurrentRoute);
    router.dispose();
  });

  return router;
});

class _BackToHomeGuard extends StatelessWidget {
  const _BackToHomeGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final router = GoRouter.of(context);
        if (router.canPop()) {
          router.pop();
        } else {
          router.goNamed(RouteNames.home);
        }
      },
      child: child,
    );
  }
}

