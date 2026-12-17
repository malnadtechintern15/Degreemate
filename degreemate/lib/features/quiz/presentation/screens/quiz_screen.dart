import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../../domain/entities/quiz_entities.dart';
import '../providers/quiz_provider.dart';
import 'quiz_result_screen.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key, required this.quizId});

  final int quizId;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  final Map<int, String> _selected = {};
  int _currentIndex = 0;
  int _elapsedSeconds = 0;
  Timer? _timer;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _submitQuiz(Quiz quiz, List<QuizQuestion> questions) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    _timer?.cancel();

    try {
      final result = await ref.read(evaluateQuizUseCaseProvider).execute(
            quiz: quiz,
            questions: questions,
            selectedAnswers: _selected,
            timeTakenSeconds: _elapsedSeconds,
          );
      ref.invalidate(quizHistoryProvider);
      ref.invalidate(progressSummaryProvider);
      if (!mounted) return;
      context.pushReplacementNamed(
        RouteNames.quizResult,
        extra: QuizResultScreenArgs(result: result, questions: questions),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizDetailProvider(widget.quizId));
    final questionsAsync = ref.watch(quizQuestionsProvider(widget.quizId));

    return Scaffold(
      appBar: CustomAppBar(
        title: quizAsync.valueOrNull?.title ?? 'Quiz',
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  AppFormatters.formatDuration(_elapsedSeconds),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: quizAsync.when(
        loading: () => const LoadingStateWidget(),
        error: (e, _) => ErrorStateWidget(message: e.toString()),
        data: (quiz) => questionsAsync.when(
          loading: () => const LoadingStateWidget(),
          error: (e, _) => ErrorStateWidget(message: e.toString()),
          data: (questions) {
            if (questions.isEmpty) {
              return const ErrorStateWidget(
                message: 'No questions available for this quiz.',
              );
            }
            final q = questions[_currentIndex];
            final chosen = _selected[q.id];
            final isLast = _currentIndex == questions.length - 1;

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(
                    value: (_currentIndex + 1) / questions.length,
                    borderRadius: BorderRadius.circular(8),
                    minHeight: 8,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Question ${_currentIndex + 1} of ${questions.length} • ${q.marks} Mark',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        q.questionText,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final key in ['A', 'B', 'C', 'D']) ...[
                          _OptionTile(
                            optionKey: key,
                            text: q.optionByKey(key),
                            selected: chosen == key,
                            onTap: () => setState(() => _selected[q.id] = key),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      if (_currentIndex > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _currentIndex--),
                            child: const Text('Previous'),
                          ),
                        ),
                      if (_currentIndex > 0) const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _submitting
                              ? null
                              : () {
                                  if (!isLast) {
                                    setState(() => _currentIndex++);
                                  } else {
                                    _submitQuiz(quiz, questions);
                                  }
                                },
                          child: Text(
                            isLast
                                ? (_submitting ? 'Grading...' : 'Submit Quiz')
                                : 'Next Question',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.optionKey,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String optionKey;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: selected ? AppColors.primaryLight.withValues(alpha: 0.55) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.lightBorder,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor:
                    selected ? AppColors.primary : AppColors.secondaryLight,
                child: Text(
                  optionKey,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: selected ? Colors.white : AppColors.secondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

