import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  static const _keyThemeMode = 'dm_theme_mode';
  static const _keyLocale = 'dm_locale';
  static const _keyOnboardingDone = 'dm_onboarding_done';
  static const _keyActiveUserId = 'dm_active_user_id';
  static const _keyStudentName = 'dm_student_name';
  static const _keyCourseName = 'dm_course_name';
  static const _keyLastRoute = 'dm_last_route';

  String get themeMode => _prefs.getString(_keyThemeMode) ?? 'light';
  Future<void> setThemeMode(String mode) async {
    await _prefs.setString(_keyThemeMode, mode);
  }

  String get localeCode => _prefs.getString(_keyLocale) ?? 'en';
  Future<void> setLocaleCode(String code) async {
    await _prefs.setString(_keyLocale, code);
  }

  bool get isOnboardingDone => _prefs.getBool(_keyOnboardingDone) ?? false;
  Future<void> setOnboardingDone(bool value) async {
    await _prefs.setBool(_keyOnboardingDone, value);
  }

  int? get activeUserId => _prefs.getInt(_keyActiveUserId);
  Future<void> setActiveUserId(int? id) async {
    if (id == null) {
      await _prefs.remove(_keyActiveUserId);
    } else {
      await _prefs.setInt(_keyActiveUserId, id);
    }
  }

  String? get savedStudentName => _prefs.getString(_keyStudentName);
  Future<void> setSavedStudentName(String? name) async {
    if (name == null || name.isEmpty) {
      await _prefs.remove(_keyStudentName);
    } else {
      await _prefs.setString(_keyStudentName, name);
    }
  }

  String? get savedCourseName => _prefs.getString(_keyCourseName);
  Future<void> setSavedCourseName(String? course) async {
    if (course == null || course.isEmpty) {
      await _prefs.remove(_keyCourseName);
    } else {
      await _prefs.setString(_keyCourseName, course);
    }
  }

  String? get lastRoute => _prefs.getString(_keyLastRoute);
  Future<void> setLastRoute(String? route) async {
    if (route == null || route.isEmpty) {
      await _prefs.remove(_keyLastRoute);
    } else {
      await _prefs.setString(_keyLastRoute, route);
    }
  }

  Future<void> clearSessionData() async {
    await _prefs.remove(_keyActiveUserId);
    await _prefs.remove(_keyStudentName);
    await _prefs.remove(_keyCourseName);
    await _prefs.remove(_keyLastRoute);
  }
}
