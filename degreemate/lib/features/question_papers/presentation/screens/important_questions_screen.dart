import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../../core/widgets/search_bar_widget.dart';
import '../../../library/presentation/providers/library_provider.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/question_paper_provider.dart';

class ImportantQuestionsScreen extends ConsumerStatefulWidget {
  const ImportantQuestionsScreen({super.key, this.subjectId});

  final int? subjectId;

  @override
  ConsumerState<ImportantQuestionsScreen> createState() =>
      _ImportantQuestionsScreenState();
}

class _ImportantQuestionsScreenState
    extends ConsumerState<ImportantQuestionsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _difficulty = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final args = (
      courseId: null,
      semesterId: null,
      subjectId: widget.subjectId,
      difficulty: _difficulty,
      query: _query,
    );
    final qasAsync = ref.watch(importantQasProvider(args));

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('importantQuestions'),
        subtitle: 'Exam-Focused Descriptive Q&A Bank',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBarWidget(
              controller: _searchCtrl,
              hintText: 'Search questions, units, or answers...',
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['All', 'Easy', 'Medium', 'Hard'].map((level) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(level),
                    selected: _difficulty == level,
                    onSelected: (_) => setState(() => _difficulty = level),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: qasAsync.when(
              loading: () => const LoadingStateWidget(),
              error: (e, _) => ErrorStateWidget(message: e.toString()),
              data: (qas) {
                if (qas.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.question_answer_outlined,
                    title: 'No Questions Found',
                    subtitle: 'Try changing your difficulty filter or search term.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: qas.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final qa = qas[index];
                    return Card(
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        title: Text(
                          qa.question,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _TagPill(text: '${qa.courseCode} • ${qa.subjectCode}'),
                              _TagPill(text: '${qa.marksWeightage} Marks'),
                              _TagPill(text: qa.difficulty),
                            ],
                          ),
                        ),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  qa.unitName,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SelectableText(
                                  qa.answer,
                                  style: const TextStyle(height: 1.5, fontSize: 13.5),
                                ),
                              ],
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () async {
                                final added = await ref
                                    .read(libraryRepositoryProvider)
                                    .toggleBookmark(
                                      itemType: 'important_qa',
                                      itemId: qa.id,
                                      title: qa.question,
                                      subtitle:
                                          '${qa.courseCode} • ${qa.marksWeightage}M',
                                    );
                                ref.invalidate(bookmarksProvider('All'));
                                ref.invalidate(progressSummaryProvider);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      added
                                          ? 'Q&A saved to Bookmarks'
                                          : 'Removed from Bookmarks',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.bookmark_outline_rounded, size: 18),
                              label: const Text('Bookmark Q&A'),
                            ),
                          ),
                        ],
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

class _TagPill extends StatelessWidget {
  const _TagPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.secondaryLight,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.secondary,
        ),
      ),
    );
  }
}

