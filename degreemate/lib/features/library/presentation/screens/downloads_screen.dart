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
import '../../../materials/presentation/providers/material_provider.dart';
import '../../../materials/presentation/screens/pdf_viewer_screen.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/library_provider.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final downloadsAsync = ref.watch(downloadsProvider);

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('downloads'),
        subtitle: 'Offline Saved PDFs on Device',
      ),
      body: downloadsAsync.when(
        loading: () => const LoadingStateWidget(),
        error: (e, _) => ErrorStateWidget(message: e.toString()),
        data: (downloads) {
          if (downloads.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.download_for_offline_outlined,
              title: 'No Offline PDFs Saved',
              subtitle:
                  'Open any study material or question paper and tap "Save Offline PDF".',
              actionLabel: 'Browse Materials',
              onAction: () => context.pushNamed(RouteNames.materials),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: downloads.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final d = downloads[index];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.secondaryLight,
                    child: const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: AppColors.secondary,
                    ),
                  ),
                  title: Text(
                    d.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${d.subtitle} • ${AppFormatters.formatBytes(d.fileSizeBytes)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () async {
                      await ref
                          .read(libraryRepositoryProvider)
                          .removeDownload(d);
                      ref.invalidate(downloadsProvider);
                      ref.invalidate(progressSummaryProvider);
                    },
                  ),
                  onTap: () async {
                    if (d.itemType == 'material') {
                      final mat = await ref
                          .read(materialRepositoryProvider)
                          .getMaterialById(d.itemId);
                      if (!context.mounted) return;
                      context.pushNamed(
                        RouteNames.pdfViewer,
                        extra: PdfViewerArgs(
                          title: d.title,
                          subtitle: d.subtitle,
                          content: mat.contentSummary,
                          localPath: d.localPath,
                        ),
                      );
                    } else {
                      context.pushNamed(RouteNames.questionPapers);
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

