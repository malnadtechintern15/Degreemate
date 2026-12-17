import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../../core/widgets/search_bar_widget.dart';
import '../../domain/entities/academic_entities.dart';
import '../providers/course_provider.dart';

class SubjectScreen extends ConsumerStatefulWidget {
  const SubjectScreen({
    super.key,
    required this.courseId,
    required this.semesterId,
    this.semester,
  });

  final int courseId;
  final int semesterId;
  final Semester? semester;

  @override
  ConsumerState<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends ConsumerState<SubjectScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(
      subjectsProvider((
        courseId: widget.courseId,
        semesterId: widget.semesterId,
        query: _query,
      )),
    );

    return Scaffold(
      appBar: CustomAppBar(
        title: widget.semester?.semesterName ?? 'Subjects',
        subtitle: widget.semester?.description,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBarWidget(
              controller: _searchCtrl,
              hintText: 'Search subject code or name...',
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          Expanded(
            child: subjectsAsync.when(
              loading: () => const LoadingStateWidget(),
              error: (e, _) => ErrorStateWidget(message: e.toString()),
              data: (subjects) {
                if (subjects.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.menu_book_outlined,
                    title: 'No Subjects Seeded for This Semester',
                    subtitle:
                        'Browse all available study materials or try Semester 1–3.',
                    actionLabel: 'Browse All Materials',
                    onAction: () => context.pushNamed(RouteNames.materials),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: subjects.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final sub = subjects[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    sub.subjectCode,
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${sub.credits} Credits',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              sub.subjectName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sub.description,
                              style: TextStyle(
                                fontSize: 13,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ActionChip(
                                  avatar: const Icon(Icons.menu_book_rounded, size: 16),
                                  label: const Text('Materials'),
                                  onPressed: () => context.pushNamed(
                                    RouteNames.materials,
                                    queryParameters: {'subjectId': '${sub.id}'},
                                  ),
                                ),
                                ActionChip(
                                  avatar: const Icon(Icons.description_outlined, size: 16),
                                  label: const Text('Papers'),
                                  onPressed: () => context.pushNamed(
                                    RouteNames.questionPapers,
                                    queryParameters: {'subjectId': '${sub.id}'},
                                  ),
                                ),
                                ActionChip(
                                  avatar: const Icon(Icons.question_answer_outlined, size: 16),
                                  label: const Text('Imp Q&A'),
                                  onPressed: () => context.pushNamed(
                                    RouteNames.importantQuestions,
                                    queryParameters: {'subjectId': '${sub.id}'},
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

