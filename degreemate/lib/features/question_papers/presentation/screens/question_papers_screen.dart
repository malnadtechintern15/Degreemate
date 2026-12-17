import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../../core/widgets/search_bar_widget.dart';
import '../../../library/presentation/providers/library_provider.dart';
import '../../../materials/presentation/screens/pdf_viewer_screen.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/question_paper_provider.dart';

class QuestionPapersScreen extends ConsumerStatefulWidget {
  const QuestionPapersScreen({super.key, this.subjectId});

  final int? subjectId;

  @override
  ConsumerState<QuestionPapersScreen> createState() =>
      _QuestionPapersScreenState();
}

class _QuestionPapersScreenState extends ConsumerState<QuestionPapersScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  int? _yearFilter;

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
      examYear: _yearFilter,
      query: _query,
    );
    final papersAsync = ref.watch(questionPapersProvider(args));

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('questionPapers'),
        subtitle: 'Previous Year University Papers',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBarWidget(
              controller: _searchCtrl,
              hintText: 'Search papers, university, subject...',
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ChoiceChip(
                  label: const Text('All Years'),
                  selected: _yearFilter == null,
                  onSelected: (_) => setState(() => _yearFilter = null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('2025'),
                  selected: _yearFilter == 2025,
                  onSelected: (_) => setState(() => _yearFilter = 2025),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('2024'),
                  selected: _yearFilter == 2024,
                  onSelected: (_) => setState(() => _yearFilter = 2024),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: papersAsync.when(
              loading: () => const LoadingStateWidget(),
              error: (e, _) => ErrorStateWidget(message: e.toString()),
              data: (papers) {
                if (papers.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.description_outlined,
                    title: 'No Question Papers Found',
                    subtitle: 'Try adjusting your year filter or search term.',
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${qp.courseCode} • ${qp.examYear} (${qp.examSession})',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.bookmark_add_outlined),
                                  tooltip: 'Bookmark Paper',
                                  onPressed: () async {
                                    final added = await ref
                                        .read(libraryRepositoryProvider)
                                        .toggleBookmark(
                                          itemType: 'question_paper',
                                          itemId: qp.id,
                                          title: qp.title,
                                          subtitle:
                                              '${qp.courseCode} • ${qp.examYear}',
                                        );
                                    ref.invalidate(bookmarksProvider('All'));
                                    ref.invalidate(progressSummaryProvider);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          added
                                              ? 'Paper bookmarked'
                                              : 'Bookmark removed',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            Text(
                              qp.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${qp.subjectCode} - ${qp.subjectName} • ${qp.universityName}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => context.pushNamed(
                                      RouteNames.pdfViewer,
                                      extra: PdfViewerArgs(
                                        title: qp.title,
                                        subtitle:
                                            '${qp.universityName} • ${qp.examYear}',
                                        content:
                                            '${qp.sampleQuestions}\n\nANSWER KEY SUMMARY:\n${qp.answerKeySummary}',
                                        itemType: 'question_paper',
                                        itemId: qp.id,
                                      ),
                                    ),
                                    icon: const Icon(Icons.visibility_rounded, size: 17),
                                    label: const Text('Open Paper'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await ref
                                        .read(libraryRepositoryProvider)
                                        .saveOfflineDownload(
                                          itemType: 'question_paper',
                                          itemId: qp.id,
                                          title: qp.title,
                                          subtitle:
                                              '${qp.courseCode} • ${qp.examYear}',
                                          bodyContent:
                                              '${qp.sampleQuestions}\n\nANSWER KEY:\n${qp.answerKeySummary}',
                                        );
                                    ref.invalidate(downloadsProvider);
                                    ref.invalidate(progressSummaryProvider);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Saved offline (${AppFormatters.formatBytes(qp.fileSizeBytes)})',
                                        ),
                                        backgroundColor: AppColors.success,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.download_rounded, size: 17),
                                  label: const Text('Save PDF'),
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

