import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../library/presentation/providers/library_provider.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/material_provider.dart';
import 'pdf_viewer_screen.dart';

class MaterialDetailsScreen extends ConsumerStatefulWidget {
  const MaterialDetailsScreen({super.key, required this.materialId});

  final int materialId;

  @override
  ConsumerState<MaterialDetailsScreen> createState() =>
      _MaterialDetailsScreenState();
}

class _MaterialDetailsScreenState extends ConsumerState<MaterialDetailsScreen> {
  bool _savingPdf = false;

  @override
  Widget build(BuildContext context) {
    final materialAsync = ref.watch(materialDetailProvider(widget.materialId));
    final bookmarkedAsync = ref.watch(
      isBookmarkedProvider((itemType: 'material', itemId: widget.materialId)),
    );
    final downloadedAsync = ref.watch(
      isDownloadedProvider((itemType: 'material', itemId: widget.materialId)),
    );

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Study Material',
        actions: [
          materialAsync.when(
            data: (m) => IconButton(
              tooltip: 'Bookmark',
              icon: Icon(
                (bookmarkedAsync.valueOrNull ?? false)
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: AppColors.primary,
              ),
              onPressed: () async {
                final added = await ref
                    .read(libraryRepositoryProvider)
                    .toggleBookmark(
                      itemType: 'material',
                      itemId: m.id,
                      title: m.title,
                      subtitle:
                          '${m.courseCode} • ${m.semesterName} • ${m.materialType}',
                    );
                ref.invalidate(isBookmarkedProvider(
                  (itemType: 'material', itemId: m.id),
                ));
                ref.invalidate(bookmarksProvider('All'));
                ref.invalidate(progressSummaryProvider);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      added ? 'Added to Bookmarks' : 'Removed from Bookmarks',
                    ),
                  ),
                );
              },
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: materialAsync.when(
        loading: () => const LoadingStateWidget(),
        error: (e, _) => ErrorStateWidget(message: e.toString()),
        data: (m) {
          final isDownloaded = downloadedAsync.valueOrNull ?? false;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Chip(label: Text(m.courseCode)),
                          Chip(label: Text(m.semesterName)),
                          Chip(label: Text(m.subjectCode)),
                          Chip(label: Text(m.materialType)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        m.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        m.subjectName,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(m.description),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(Icons.storage_rounded, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Size: ${AppFormatters.formatBytes(m.fileSizeBytes)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          const Spacer(),
                          Icon(
                            m.isRead
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked,
                            size: 16,
                            color: m.isRead ? AppColors.success : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            m.isRead ? 'Completed' : 'Unread',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CustomButton(
                label: 'Open Offline Reader / PDF View',
                icon: Icons.chrome_reader_mode_rounded,
                onPressed: () {
                  context.pushNamed(
                    RouteNames.pdfViewer,
                    extra: PdfViewerArgs(
                      title: m.title,
                      subtitle: '${m.courseCode} • ${m.subjectName}',
                      content: m.contentSummary,
                      itemType: 'material',
                      itemId: m.id,
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              CustomButton(
                label: isDownloaded
                    ? 'Saved Offline (Regenerate PDF)'
                    : 'Save Offline PDF to Downloads',
                icon: isDownloaded
                    ? Icons.download_done_rounded
                    : Icons.download_rounded,
                isOutlined: true,
                isLoading: _savingPdf,
                onPressed: () async {
                  setState(() => _savingPdf = true);
                  try {
                    await ref
                        .read(libraryRepositoryProvider)
                        .saveOfflineDownload(
                          itemType: 'material',
                          itemId: m.id,
                          title: m.title,
                          subtitle: '${m.courseCode} • ${m.subjectName}',
                          bodyContent: m.contentSummary,
                        );
                    ref.invalidate(isDownloadedProvider(
                      (itemType: 'material', itemId: m.id),
                    ));
                    ref.invalidate(downloadsProvider);
                    ref.invalidate(progressSummaryProvider);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('PDF saved offline in Downloads!'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  } finally {
                    if (mounted) setState(() => _savingPdf = false);
                  }
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  await ref
                      .read(materialRepositoryProvider)
                      .markAsRead(m.id, isRead: !m.isRead);
                  ref.invalidate(materialDetailProvider(m.id));
                  ref.invalidate(progressSummaryProvider);
                },
                icon: Icon(
                  m.isRead
                      ? Icons.remove_done_rounded
                      : Icons.check_circle_outline_rounded,
                ),
                label: Text(
                  m.isRead ? 'Mark as Unread' : 'Mark Material as Completed',
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Notes Preview',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    m.contentSummary,
                    style: const TextStyle(height: 1.55, fontSize: 14),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

