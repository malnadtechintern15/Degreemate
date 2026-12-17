import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/config/app_config.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsProvider);
    final isDark = settings.themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: CustomAppBar(title: l10n.text('settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
              title: Text(
                l10n.text('darkMode'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('Switch between Light and Dark reading themes'),
              value: isDark,
              onChanged: (val) =>
                  ref.read(appSettingsProvider.notifier).toggleDarkMode(val),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.translate_rounded, color: AppColors.secondary),
              title: Text(
                l10n.text('language'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                settings.locale.languageCode == 'kn' ? 'ಕನ್ನಡ (Kannada)' : 'English',
              ),
              trailing: DropdownButton<String>(
                value: settings.locale.languageCode,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 'en', child: Text('English')),
                  DropdownMenuItem(value: 'kn', child: Text('ಕನ್ನಡ')),
                ],
                onChanged: (code) {
                  if (code != null) {
                    ref.read(appSettingsProvider.notifier).setLanguage(code);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.offline_pin_rounded, color: AppColors.success),
              title: Text(
                'Offline Storage Mode',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'All courses, notes, quizzes, and PDFs are stored locally on device (v${AppConfig.appVersion}).',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

