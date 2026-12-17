import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../materials/presentation/providers/material_provider.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/course_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).valueOrNull;
    final summaryAsync = ref.watch(progressSummaryProvider);
    final coursesAsync = ref.watch(coursesProvider);
    final recentMaterialsAsync = ref.watch(
      materialsProvider((
        courseId: null,
        semesterId: null,
        subjectId: null,
        materialType: null,
        query: '',
      )),
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.school_rounded, size: 19, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.text('appName'),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                Text(
                  l10n.text('offlineReady'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.text('bookmarks'),
            icon: const Icon(Icons.bookmark_outline_rounded),
            onPressed: () => context.pushNamed(RouteNames.bookmarks),
          ),
          Stack(
            children: [
              IconButton(
                tooltip: l10n.text('notifications'),
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => context.pushNamed(RouteNames.notifications),
              ),
              if ((summaryAsync.valueOrNull?.unreadNotificationsCount ?? 0) > 0)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(progressSummaryProvider);
          ref.invalidate(coursesProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${user?.fullName ?? 'Student'}!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Your degree notes, past papers, Q&As, and quizzes are ready offline.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  summaryAsync.when(
                    data: (s) => Row(
                      children: [
                        _MiniStat(label: 'Read', value: '${s.materialsRead}/${s.totalMaterials}'),
                        const SizedBox(width: 12),
                        _MiniStat(label: 'Avg Quiz', value: '${s.averageQuizScore}%'),
                        const SizedBox(width: 12),
                        _MiniStat(label: 'Notes', value: '${s.personalNotesCount}'),
                        const SizedBox(width: 12),
                        _MiniStat(label: 'Saved PDFs', value: '${s.downloadsCount}'),
                      ],
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Hub Grid
            Text(
              'Study Hub',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.05,
              children: [
                _HubTile(
                  icon: Icons.picture_as_pdf_rounded,
                  label: 'Materials',
                  color: AppColors.primary,
                  onTap: () => context.pushNamed(RouteNames.materials),
                ),
                _HubTile(
                  icon: Icons.description_rounded,
                  label: 'Papers',
                  color: AppColors.secondary,
                  onTap: () => context.pushNamed(RouteNames.questionPapers),
                ),
                _HubTile(
                  icon: Icons.question_answer_rounded,
                  label: 'Imp Q&A',
                  color: AppColors.warning,
                  onTap: () => context.pushNamed(RouteNames.importantQuestions),
                ),
                _HubTile(
                  icon: Icons.key_rounded,
                  label: 'Answer Keys',
                  color: AppColors.success,
                  onTap: () => context.pushNamed(RouteNames.answerKeys),
                ),
                _HubTile(
                  icon: Icons.download_for_offline_rounded,
                  label: 'Downloads',
                  color: AppColors.primaryDark,
                  onTap: () => context.pushNamed(RouteNames.downloads),
                ),
                _HubTile(
                  icon: Icons.trending_up_rounded,
                  label: 'Progress',
                  color: AppColors.info,
                  onTap: () => context.pushNamed(RouteNames.progress),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Degree Programs
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Degree Programs',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: () => context.goNamed(RouteNames.courses),
                  child: const Text('See All'),
                ),
              ],
            ),
            SizedBox(
              height: 112,
              child: coursesAsync.when(
                loading: () => const LoadingStateWidget(message: 'Loading courses...'),
                error: (e, _) => ErrorStateWidget(message: e.toString()),
                data: (courses) => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: courses.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final course = courses[index];
                    return SizedBox(
                      width: 170,
                      child: Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => context.pushNamed(
                            RouteNames.semesters,
                            pathParameters: {'courseId': '${course.id}'},
                            extra: course,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    course.courseCode,
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Text(
                                  course.courseName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Recent Materials
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Study Materials',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: () => context.pushNamed(RouteNames.materials),
                  child: const Text('Browse All'),
                ),
              ],
            ),
            recentMaterialsAsync.when(
              loading: () => const LoadingStateWidget(),
              error: (e, _) => ErrorStateWidget(message: e.toString()),
              data: (materials) => Column(
                children: materials.take(4).map((m) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.secondaryLight,
                        child: const Icon(
                          Icons.menu_book_rounded,
                          color: AppColors.secondary,
                        ),
                      ),
                      title: Text(
                        m.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${m.courseCode} • ${m.semesterName} • ${m.materialType}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Icon(
                        m.isRead
                            ? Icons.check_circle_rounded
                            : Icons.chevron_right_rounded,
                        color: m.isRead ? AppColors.success : null,
                      ),
                      onTap: () => context.pushNamed(
                        RouteNames.materialDetails,
                        pathParameters: {'id': '${m.id}'},
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

