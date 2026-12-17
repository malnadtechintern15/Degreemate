import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/quiz_provider.dart';

class QuizHistoryScreen extends ConsumerWidget {
  const QuizHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(quizHistoryProvider);

    return Scaffold(
      appBar: const CustomAppBar(
        title: 'Quiz History',
        subtitle: 'All past quiz scores stored offline',
      ),
      body: historyAsync.when(
        loading: () => const LoadingStateWidget(),
        error: (e, _) => ErrorStateWidget(message: e.toString()),
        data: (history) {
          if (history.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.history_rounded,
              title: 'No Quiz Attempts Yet',
              subtitle: 'Complete any MCQ quiz to view your score history here.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: history.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final r = history[index];
              final passed = r.status == 'Passed';
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: passed
                        ? AppColors.primaryLight
                        : AppColors.danger.withValues(alpha: 0.14),
                    child: Icon(
                      passed ? Icons.check_rounded : Icons.close_rounded,
                      color: passed ? AppColors.primaryDark : AppColors.danger,
                    ),
                  ),
                  title: Text(
                    r.quizTitle,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Score ${r.score}/${r.totalMarks} (${r.percentage}%) • ${AppFormatters.formatDateTime(r.attemptedAt)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () async {
                      await ref
                          .read(quizRepositoryProvider)
                          .deleteQuizResult(r.id);
                      ref.invalidate(quizHistoryProvider);
                      ref.invalidate(progressSummaryProvider);
                    },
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

