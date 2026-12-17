import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/student_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';

final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  return AuthLocalDataSource(
    ref.watch(appDatabaseProvider),
    ref.watch(localStorageServiceProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(authLocalDataSourceProvider));
});

final authUseCasesProvider = Provider<AuthUseCases>((ref) {
  return AuthUseCases(ref.watch(authRepositoryProvider));
});

class AuthController extends StateNotifier<AsyncValue<StudentUser?>> {
  AuthController(this._useCases) : super(const AsyncValue.loading()) {
    _loadFuture = loadSession();
  }

  final AuthUseCases _useCases;
  late Future<StudentUser?> _loadFuture;

  Future<StudentUser?> loadSession() async {
    state = const AsyncValue.loading();
    try {
      final user = await _useCases.getCurrentUser();
      state = AsyncValue.data(user);
      return user;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<StudentUser?> ensureSessionLoaded() async {
    if (state is AsyncData<StudentUser?>) {
      return state.valueOrNull;
    }
    return _loadFuture;
  }

  Future<void> enterAsStudent({
    required String studentName,
    required String courseName,
  }) async {
    final user = await _useCases.enterAsStudent(
      studentName: studentName,
      courseName: courseName,
    );
    state = AsyncValue.data(user);
  }

  Future<void> login(String email, String password) async {
    final user = await _useCases.login(email: email, password: password);
    state = AsyncValue.data(user);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String rollNumber,
    required int courseId,
    required int semesterId,
    required String password,
  }) async {
    final user = await _useCases.register(
      fullName: fullName,
      email: email,
      rollNumber: rollNumber,
      courseId: courseId,
      semesterId: semesterId,
      password: password,
    );
    state = AsyncValue.data(user);
  }

  Future<void> resetPassword(String email, String newPassword) async {
    await _useCases.resetPassword(email: email, newPassword: newPassword);
  }

  Future<void> updateProfile({
    required String fullName,
    required String rollNumber,
    required int courseId,
    required int semesterId,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final updated = await _useCases.updateProfile(
      userId: current.id,
      fullName: fullName,
      rollNumber: rollNumber,
      courseId: courseId,
      semesterId: semesterId,
    );
    state = AsyncValue.data(updated);
  }

  Future<void> logout() async {
    await _useCases.logout();
    state = const AsyncValue.data(null);
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<StudentUser?>>((ref) {
  return AuthController(ref.watch(authUseCasesProvider));
});

class AppSettingsState {
  const AppSettingsState({
    required this.themeMode,
    required this.locale,
    required this.onboardingDone,
  });

  final ThemeMode themeMode;
  final Locale locale;
  final bool onboardingDone;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool? onboardingDone,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }
}

class AppSettingsController extends StateNotifier<AppSettingsState> {
  AppSettingsController(this._storage)
      : super(
          AppSettingsState(
            themeMode: _storage.themeMode == 'dark' ? ThemeMode.dark : ThemeMode.light,
            locale: Locale(_storage.localeCode),
            onboardingDone: _storage.isOnboardingDone,
          ),
        );

  final LocalStorageService _storage;

  Future<void> toggleDarkMode(bool isDark) async {
    await _storage.setThemeMode(isDark ? 'dark' : 'light');
    state = state.copyWith(
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
    );
  }

  Future<void> setLanguage(String code) async {
    await _storage.setLocaleCode(code);
    state = state.copyWith(locale: Locale(code));
  }

  Future<void> completeOnboarding() async {
    await _storage.setOnboardingDone(true);
    state = state.copyWith(onboardingDone: true);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsController, AppSettingsState>((ref) {
  return AppSettingsController(ref.watch(localStorageServiceProvider));
});

