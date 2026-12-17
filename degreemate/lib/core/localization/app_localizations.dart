import 'package:flutter/material.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('kn'),
  ];

  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'appName': 'DegreeMate',
      'tagline': 'Study Materials Hub',
      'home': 'Home',
      'courses': 'Courses',
      'quizzes': 'Quizzes',
      'notes': 'Notes',
      'profile': 'Profile',
      'materials': 'Study Materials',
      'questionPapers': 'Question Papers',
      'importantQuestions': 'Important Q&A',
      'answerKeys': 'Answer Keys',
      'bookmarks': 'Bookmarks',
      'downloads': 'Downloads',
      'notifications': 'Notifications',
      'progress': 'Study Progress',
      'settings': 'Settings',
      'darkMode': 'Dark Mode',
      'language': 'Language',
      'searchHint': 'Search notes, subjects, papers...',
      'offlineReady': 'Offline Ready',
      'logout': 'Sign Out',
    },
    'kn': {
      'appName': 'ಡಿಗ್ರೀಮೇಟ್',
      'tagline': 'ಅಧ್ಯಯನ ಸಾಮಗ್ರಿ ಕೇಂದ್ರ',
      'home': 'ಮುಖಪುಟ',
      'courses': 'ಕೋರ್ಸ್‌ಗಳು',
      'quizzes': 'ರಸಪ್ರಶ್ನೆಗಳು',
      'notes': 'ಟಿಪ್ಪಣಿಗಳು',
      'profile': 'ಪ್ರೊಫೈಲ್',
      'materials': 'ಅಧ್ಯಯನ ಸಾಮಗ್ರಿಗಳು',
      'questionPapers': 'ಪ್ರಶ್ನೆ ಪತ್ರಿಕೆಗಳು',
      'importantQuestions': 'ಪ್ರಮುಖ ಪ್ರಶ್ನೋತ್ತರಗಳು',
      'answerKeys': 'ಉತ್ತರ ಕೀಲಿಗಳು',
      'bookmarks': 'ಬುಕ್‌ಮಾರ್ಕ್‌ಗಳು',
      'downloads': 'ಡೌನ್‌ಲೋಡ್‌ಗಳು',
      'notifications': 'ಸೂಚನೆಗಳು',
      'progress': 'ಅಧ್ಯಯನ ಪ್ರಗತಿ',
      'settings': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
      'darkMode': 'ಡಾರ್ಕ್ ಮೋಡ್',
      'language': 'ಭಾಷೆ',
      'searchHint': 'ಟಿಪ್ಪಣಿಗಳು, ವಿಷಯಗಳು ಹುಡುಕಿ...',
      'offlineReady': 'ಆಫ್‌ಲೈನ್ ಸಿದ್ಧ',
      'logout': 'ಲಾಗ್ ಔಟ್',
    },
  };

  String text(String key) {
    final code = locale.languageCode;
    return _localizedValues[code]?[key] ?? _localizedValues['en']?[key] ?? key;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'kn'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

