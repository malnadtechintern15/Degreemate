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
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/library_provider.dart';

class BookmarksScreen extends ConsumerStatefulWidget {
  const BookmarksScreen({super.key});

  @override
  ConsumerState<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends ConsumerState<BookmarksScreen> {
  String _selectedType = 'All';

  static const _types = <String, String>{
    'All': 'All',
    'material': 'Materials',
    'question_paper': 'Papers',
    'important_qa': 'Imp Q&A',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bookmarksAsync = ref.watch(bookmarksProvider(_selectedType));

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('bookmarks'),
        subtitle: 'Quick Access to Saved Resources',
      ),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: _types.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: _selectedType == entry.key,
                    onSelected: (_) => setState(() => _selectedType = entry.key),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: bookmarksAsync.when(
              loading: () => const LoadingStateWidget(),
              error: (e, _) => ErrorStateWidget(message: e.toString()),
              data: (bookmarks) {
                if (bookmarks.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.bookmark_border_rounded,
                    title: 'No Bookmarks Saved',
                    subtitle: 'Bookmark materials, papers, or Q&As for quick revision.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: bookmarks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final b = bookmarks[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryLight,
                          child: const Icon(
                            Icons.bookmark_rounded,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        title: Text(
                          b.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${b.subtitle} • ${AppFormatters.formatDate(b.createdAt)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () async {
                            await ref
                                .read(libraryRepositoryProvider)
                                .removeBookmark(b.id);
                            ref.invalidate(bookmarksProvider(_selectedType));
                            ref.invalidate(bookmarksProvider('All'));
                            ref.invalidate(progressSummaryProvider);
                          },
                        ),
                        onTap: () {
                          if (b.itemType == 'material') {
                            context.pushNamed(
                              RouteNames.materialDetails,
                              pathParameters: {'id': '${b.itemId}'},
                            );
                          } else if (b.itemType == 'question_paper') {
                            context.pushNamed(RouteNames.questionPapers);
                          } else if (b.itemType == 'important_qa') {
                            context.pushNamed(RouteNames.importantQuestions);
                          }
                        },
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

