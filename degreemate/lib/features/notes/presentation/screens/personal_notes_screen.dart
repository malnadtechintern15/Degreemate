import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../../../../core/widgets/search_bar_widget.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../../domain/entities/personal_note.dart';
import '../providers/notes_provider.dart';

class PersonalNotesScreen extends ConsumerStatefulWidget {
  const PersonalNotesScreen({super.key});

  @override
  ConsumerState<PersonalNotesScreen> createState() =>
      _PersonalNotesScreenState();
}

class _PersonalNotesScreenState extends ConsumerState<PersonalNotesScreen> {
  final _searchCtrl = TextEditingController();

  static const _categories = [
    'All',
    'General',
    'Programming',
    'Database',
    'Commerce',
    'Management',
    'Exam',
  ];

  static const _noteColors = [
    '#CCFBF1',
    '#E0F2FE',
    '#FEF3C7',
    '#FCE7F3',
    '#EDE9FE',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _parseColor(String hex, Brightness brightness) {
    final cleaned = hex.replaceAll('#', '');
    final val = int.tryParse(cleaned, radix: 16);
    if (val == null) return AppColors.primaryLight;
    final base = Color(0xFF000000 | val);
    return brightness == Brightness.dark
        ? base.withValues(alpha: 0.22)
        : base;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notesAsync = ref.watch(notesControllerProvider);
    final controller = ref.read(notesControllerProvider.notifier);
    final brightness = Theme.of(context).brightness;

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('notes'),
        subtitle: 'Create, Tag, Color & Pin Revision Notes',
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNoteEditor(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Note'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBarWidget(
              controller: _searchCtrl,
              hintText: 'Search notes by title, content, or tags...',
              onChanged: (q) => controller.loadNotes(query: q),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                return ChoiceChip(
                  label: Text(cat),
                  selected: controller.currentCategory == cat,
                  onSelected: (_) => controller.loadNotes(category: cat),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: notesAsync.when(
              loading: () => const LoadingStateWidget(),
              error: (e, _) => ErrorStateWidget(
                message: e.toString(),
                onRetry: () => controller.loadNotes(),
              ),
              data: (notes) {
                if (notes.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.sticky_note_2_outlined,
                    title: 'No Study Notes Yet',
                    subtitle: 'Tap "New Note" to create quick revision sticky notes.',
                    actionLabel: 'Create Note',
                    onAction: () => _openNoteEditor(context),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  itemCount: notes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return Card(
                      color: _parseColor(note.colorHex, brightness),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openNoteEditor(context, existing: note),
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
                                      color: Colors.black.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      note.category,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: note.isPinned ? 'Unpin' : 'Pin Note',
                                    icon: Icon(
                                      note.isPinned
                                          ? Icons.push_pin_rounded
                                          : Icons.push_pin_outlined,
                                      size: 20,
                                      color: note.isPinned
                                          ? AppColors.primaryDark
                                          : null,
                                    ),
                                    onPressed: () => controller.togglePin(note),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete Note',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 20,
                                      color: AppColors.danger,
                                    ),
                                    onPressed: () async {
                                      await controller.deleteNote(note.id);
                                      ref.invalidate(progressSummaryProvider);
                                    },
                                  ),
                                ],
                              ),
                              Text(
                                note.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                note.content,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(height: 1.45, fontSize: 13.5),
                              ),
                              if (note.tags.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: note.tags
                                      .map((t) => Chip(
                                            label: Text(
                                              '#$t',
                                              style: const TextStyle(fontSize: 11),
                                            ),
                                            visualDensity: VisualDensity.compact,
                                          ))
                                      .toList(),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                'Updated ${AppFormatters.formatDate(note.updatedAt)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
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

  Future<void> _openNoteEditor(
    BuildContext context, {
    PersonalNote? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    final tagsCtrl =
        TextEditingController(text: existing?.tags.join(', ') ?? '');
    var category = existing?.category ?? 'General';
    var colorHex = existing?.colorHex ?? '#CCFBF1';
    var isPinned = existing?.isPinned ?? false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'New Study Note' : 'Edit Study Note',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Note Content *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tagsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tags (comma separated)',
                    hintText: 'e.g. DBMS, Exam, Unit2',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _categories.contains(category) ? category : 'General',
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: _categories
                      .where((c) => c != 'All')
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => category = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Card Color: ', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    for (final hex in _noteColors)
                      GestureDetector(
                        onTap: () => setModalState(() => colorHex = hex),
                        child: Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: _parseColor(hex, Brightness.light),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorHex == hex
                                  ? AppColors.primaryDark
                                  : Colors.grey.shade400,
                              width: colorHex == hex ? 2.5 : 1,
                            ),
                          ),
                        ),
                      ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                        color: isPinned ? AppColors.primary : null,
                      ),
                      onPressed: () => setModalState(() => isPinned = !isPinned),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await ref.read(notesControllerProvider.notifier).saveNote(
                            id: existing?.id,
                            title: titleCtrl.text,
                            content: contentCtrl.text,
                            tags: tagsCtrl.text.split(','),
                            category: category,
                            colorHex: colorHex,
                            isPinned: isPinned,
                            createdAt: existing?.createdAt,
                          );
                      ref.invalidate(progressSummaryProvider);
                      if (ctx.mounted) Navigator.pop(ctx);
                    } on AppException catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(e.message),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    }
                  },
                  child: Text(existing == null ? 'Save Note' : 'Update Note'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    titleCtrl.dispose();
    contentCtrl.dispose();
    tagsCtrl.dispose();
  }
}

