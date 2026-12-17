import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/custom_app_bar.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/error_state_widget.dart';
import '../../../../core/widgets/loading_state_widget.dart';
import '../providers/progress_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.text('notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              await ref
                  .read(progressRepositoryProvider)
                  .markAllNotificationsRead();
              ref.invalidate(notificationsProvider);
              ref.invalidate(progressSummaryProvider);
            },
            child: const Text('Mark All Read'),
          ),
        ],
      ),
      body: notifsAsync.when(
        loading: () => const LoadingStateWidget(),
        error: (e, _) => ErrorStateWidget(message: e.toString()),
        data: (notifs) {
          if (notifs.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.notifications_none_rounded,
              title: 'No Notifications',
              subtitle: 'You are all caught up on your study updates!',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final n = notifs[index];
              return Card(
                color: n.isRead
                    ? null
                    : AppColors.primaryLight.withValues(alpha: 0.3),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: n.isRead
                        ? Colors.grey.withValues(alpha: 0.15)
                        : AppColors.primaryLight,
                    child: Icon(
                      n.isRead
                          ? Icons.notifications_none_rounded
                          : Icons.notifications_active_rounded,
                      color: n.isRead ? Colors.grey : AppColors.primaryDark,
                    ),
                  ),
                  title: Text(
                    n.title,
                    style: TextStyle(
                      fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(n.message, style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(
                        '${n.notificationType} • ${AppFormatters.formatDate(n.createdAt)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.primary),
                      ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () async {
                      await ref
                          .read(progressRepositoryProvider)
                          .deleteNotification(n.id);
                      ref.invalidate(notificationsProvider);
                      ref.invalidate(progressSummaryProvider);
                    },
                  ),
                  onTap: () async {
                    await ref
                        .read(progressRepositoryProvider)
                        .markNotificationRead(n.id, isRead: !n.isRead);
                    ref.invalidate(notificationsProvider);
                    ref.invalidate(progressSummaryProvider);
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

