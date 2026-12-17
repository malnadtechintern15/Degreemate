import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../../core/widgets/search_bar_widget.dart';
import '../providers/question_paper_provider.dart';

class AnswerKeysScreen extends ConsumerStatefulWidget {
  const AnswerKeysScreen({super.key});

  @override
  ConsumerState<AnswerKeysScreen> createState() => _AnswerKeysScreenState();
}

class _AnswerKeysScreenState extends ConsumerState<AnswerKeysScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final papersAsync = ref.watch(
      questionPapersProvider((
        courseId: null,
        semesterId: null,
        subjectId: null,
        examYear: null,
        query: _query,
      )),
    );

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('answerKeys'),
        subtitle: 'Official Solutions & Marking Guides',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBarWidget(
              controller: _searchCtrl,
              hintText: 'Search answer keys by subject or year...',
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          Expanded(
            child: papersAsync.when(
              loading: () => const LoadingStateWidget(),
              error: (e, _) => ErrorStateWidget(message: e.toString()),
              data: (papers) {
                if (papers.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.key_outlined,
                    title: 'No Answer Keys Found',
                    subtitle: 'Try searching with another subject keyword.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: papers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final qp = papers[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.key_rounded, color: AppColors.success, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  '${qp.courseCode} • ${qp.subjectCode} • ${qp.examYear}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              qp.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: SelectableText(
                                qp.answerKeySummary,
                                style: const TextStyle(height: 1.5, fontSize: 13),
                              ),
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

