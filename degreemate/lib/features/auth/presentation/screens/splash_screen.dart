import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/router/route_paths.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/providers/core_providers.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    final authNotifier = ref.read(authControllerProvider.notifier);
    final results = await Future.wait<Object?>([
      Future<void>.delayed(const Duration(milliseconds: 900)),
      authNotifier.ensureSessionLoaded(),
    ]);
    if (!mounted) return;

    final user = results[1];
    if (user != null) {
      final lastRoute = ref.read(localStorageServiceProvider).lastRoute;
      if (lastRoute != null &&
          lastRoute.startsWith('/') &&
          lastRoute != RoutePaths.splash &&
          lastRoute != RoutePaths.login &&
          lastRoute != RoutePaths.onboarding) {
        try {
          context.go(lastRoute);
          return;
        } catch (_) {
          // Fallback cleanly to home if a previously saved route is invalid
        }
      }
      context.goNamed(RouteNames.home);
      return;
    }

    final settings = ref.read(appSettingsProvider);
    if (!settings.onboardingDone) {
      context.goNamed(RouteNames.onboarding);
    } else {
      context.goNamed(RouteNames.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'DegreeMate',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Study Materials Hub • Offline Ready',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 32),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
