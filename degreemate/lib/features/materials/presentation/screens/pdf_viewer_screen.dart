import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../library/presentation/providers/library_provider.dart';
import '../../../progress/presentation/providers/progress_provider.dart';

class PdfViewerArgs {
  const PdfViewerArgs({
    required this.title,
    required this.subtitle,
    required this.content,
    this.itemType,
    this.itemId,
    this.localPath,
  });

  final String title;
  final String subtitle;
  final String content;
  final String? itemType;
  final int? itemId;
  final String? localPath;
}

class PdfViewerScreen extends ConsumerStatefulWidget {
  const PdfViewerScreen({super.key, required this.args});

  final PdfViewerArgs args;

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  double _fontSize = 15;
  bool _nightMode = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = _nightMode ? const Color(0xFF0F172A) : Colors.white;
    final fgColor = _nightMode ? const Color(0xFFE2E8F0) : AppColors.lightText;
    final sections = widget.args.content
        .split('\n\n')
        .where((e) => e.trim().isNotEmpty)
        .toList();

    return Scaffold(
      appBar: CustomAppBar(
        title: widget.args.title,
        subtitle: widget.args.subtitle,
        actions: [
          IconButton(
            tooltip: 'Decrease Font Size',
            icon: const Icon(Icons.text_decrease_rounded),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize - 1.5).clamp(12, 26)),
          ),
          IconButton(
            tooltip: 'Increase Font Size',
            icon: const Icon(Icons.text_increase_rounded),
            onPressed: () =>
                setState(() => _fontSize = (_fontSize + 1.5).clamp(12, 26)),
          ),
          IconButton(
            tooltip: 'Night Reading Mode',
            icon: Icon(
              _nightMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => setState(() => _nightMode = !_nightMode),
          ),
          if (widget.args.itemType != null && widget.args.itemId != null)
            IconButton(
              tooltip: 'Save Offline PDF',
              icon: const Icon(Icons.download_rounded),
              onPressed: () async {
                await ref
                    .read(libraryRepositoryProvider)
                    .saveOfflineDownload(
                      itemType: widget.args.itemType!,
                      itemId: widget.args.itemId!,
                      title: widget.args.title,
                      subtitle: widget.args.subtitle,
                      bodyContent: widget.args.content,
                    );
                ref.invalidate(downloadsProvider);
                ref.invalidate(progressSummaryProvider);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Offline PDF exported to Downloads.'),
                    backgroundColor: AppColors.success,
                  ),
                );
              },
            ),
        ],
      ),
      body: Container(
        color: _nightMode ? const Color(0xFF020617) : const Color(0xFFE2E8F0),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.args.localPath != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Offline PDF Path: ${widget.args.localPath}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ...List.generate(sections.length, (i) {
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'SECTION ${i + 1}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          'Page ${i + 1} of ${sections.length}',
                          style: TextStyle(
                            fontSize: 11,
                            color: fgColor.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    SelectableText(
                      sections[i],
                      style: TextStyle(
                        fontSize: _fontSize,
                        height: 1.65,
                        color: fgColor,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

