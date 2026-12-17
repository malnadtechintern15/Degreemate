import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/router/route_names.dart';
import '../../app/router/route_paths.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? leading;

  static const Set<String> _topLevelPaths = {
    RoutePaths.home,
    RoutePaths.courses,
    RoutePaths.quizHome,
    RoutePaths.notes,
    RoutePaths.profile,
    RoutePaths.login,
    RoutePaths.onboarding,
    RoutePaths.splash,
  };

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    Widget? resolvedLeading = leading;
    if (resolvedLeading == null && !Navigator.of(context).canPop()) {
      final path = GoRouterState.of(context).uri.path;
      if (!_topLevelPaths.contains(path)) {
        resolvedLeading = BackButton(
          onPressed: () => context.goNamed(RouteNames.home),
        );
      }
    }

    return AppBar(
      leading: resolvedLeading,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (subtitle != null && subtitle!.isNotEmpty)
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      actions: actions,
    );
  }
}
