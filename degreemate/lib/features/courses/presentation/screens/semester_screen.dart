import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../domain/entities/academic_entities.dart';
import '../providers/course_provider.dart';

class SemesterScreen extends ConsumerWidget {
  const SemesterScreen({
    super.key,
    required this.courseId,
    this.course,
  });

  final int courseId;
  final Course? course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semestersAsync = ref.watch(semestersByCourseProvider(courseId));

    return Scaffold(
      appBar: CustomAppBar(
        title: course != null ? '${course!.courseCode} Semesters' : 'Semesters',
        subtitle: course?.courseName,
      ),
      body: semestersAsync.when(
        loading: () => const LoadingStateWidget(),
        error: (e, _) => ErrorStateWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(semestersByCourseProvider(courseId)),
        ),
        data: (semesters) {
          if (semesters.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.calendar_view_month_rounded,
              title: 'No Semesters Available',
              subtitle: 'This course does not have semesters configured yet.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: semesters.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final s = semesters[index];
              return Card(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      'S${s.semesterNumber}',
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Text(
                    s.semesterName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    s.description,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pushNamed(
                    RouteNames.subjects,
                    pathParameters: {
                      'courseId': '$courseId',
                      'semesterId': '${s.id}',
                    },
                    extra: s,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

