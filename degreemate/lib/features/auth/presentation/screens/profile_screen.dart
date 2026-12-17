import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../courses/presentation/providers/course_provider.dart';
import '../providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userAsync = ref.watch(authControllerProvider);
    final coursesAsync = ref.watch(coursesProvider);

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.pushNamed(RouteNames.settings),
          ),
        ],
      ),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (user) {
          if (user == null) {
            return Center(
              child: CustomButton(
                label: 'Sign In',
                fullWidth: false,
                onPressed: () => context.goNamed(RouteNames.login),
              ),
            );
          }

          final courseCode = coursesAsync.valueOrNull
                  ?.where((c) => c.id == user.courseId)
                  .map((c) => c.courseCode)
                  .firstOrNull ??
              'Course #${user.courseId}';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      child: Text(
                        user.fullName.isNotEmpty
                            ? user.fullName[0].toUpperCase()
                            : 'S',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user.email,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${user.rollNumber} • $courseCode',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                      onPressed: () => _showEditProfileDialog(context, ref, user.fullName, user.rollNumber, user.courseId, user.semesterId),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _MenuTile(
                icon: Icons.bar_chart_rounded,
                title: l10n.text('progress'),
                subtitle: 'Track reading completion and quiz scores',
                onTap: () => context.pushNamed(RouteNames.progress),
              ),
              _MenuTile(
                icon: Icons.bookmark_rounded,
                title: l10n.text('bookmarks'),
                subtitle: 'Saved materials, papers, and Q&As',
                onTap: () => context.pushNamed(RouteNames.bookmarks),
              ),
              _MenuTile(
                icon: Icons.download_done_rounded,
                title: l10n.text('downloads'),
                subtitle: 'Offline PDF documents saved on device',
                onTap: () => context.pushNamed(RouteNames.downloads),
              ),
              _MenuTile(
                icon: Icons.notifications_outlined,
                title: l10n.text('notifications'),
                subtitle: 'Study alerts and exam reminders',
                onTap: () => context.pushNamed(RouteNames.notifications),
              ),
              _MenuTile(
                icon: Icons.settings_outlined,
                title: l10n.text('settings'),
                subtitle: 'Theme mode (Light / Dark) & Language (EN / KN)',
                onTap: () => context.pushNamed(RouteNames.settings),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authControllerProvider.notifier).logout();
                  if (!context.mounted) return;
                  context.goNamed(RouteNames.login);
                },
                icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
                label: Text(
                  l10n.text('logout'),
                  style: const TextStyle(color: AppColors.danger),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.danger),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
    String currentRoll,
    int currentCourseId,
    int currentSemesterId,
  ) async {
    final nameCtrl = TextEditingController(text: currentName);
    final rollCtrl = TextEditingController(text: currentRoll);
    var courseId = currentCourseId;
    var semesterId = currentSemesterId;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Edit Profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: rollCtrl,
                decoration: const InputDecoration(labelText: 'Roll Number'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ref.read(authControllerProvider.notifier).updateProfile(
                        fullName: nameCtrl.text,
                        rollNumber: rollCtrl.text,
                        courseId: courseId,
                        semesterId: semesterId,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } on AppException catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.message)),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    rollCtrl.dispose();
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primaryLight,
          child: Icon(icon, color: AppColors.primaryDark),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

