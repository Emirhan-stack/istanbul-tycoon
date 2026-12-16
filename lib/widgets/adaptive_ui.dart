import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

bool isApplePlatform(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

PageRoute<T> adaptivePageRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  if (isApplePlatform(context)) {
    return CupertinoPageRoute<T>(builder: builder);
  }
  return MaterialPageRoute<T>(builder: builder);
}

Future<bool> showAdaptiveConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Onayla',
  String cancelLabel = 'Vazgeç',
  bool isDestructive = false,
}) async {
  if (isApplePlatform(context)) {
    final res = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: AppTheme.space8),
          child: Text(message),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: isDestructive,
            isDefaultAction: !isDestructive,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: AppTheme.cardTitle),
      content: Text(message, style: AppTheme.body),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: AppTheme.dangerRed,
                  foregroundColor: AppTheme.textPrimary,
                )
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return res ?? false;
}

class AdaptiveSheetOption<T> {
  final T value;
  final String title;
  final String? subtitle;
  final IconData? icon;

  const AdaptiveSheetOption({
    required this.value,
    required this.title,
    this.subtitle,
    this.icon,
  });
}

Future<T?> showAdaptiveActionPicker<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<AdaptiveSheetOption<T>> options,
}) {
  if (isApplePlatform(context)) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        message: subtitle != null ? Text(subtitle) : null,
        actions: options
            .map(
              (o) => CupertinoActionSheetAction(
                onPressed: () => Navigator.of(ctx).pop(o.value),
                child: Text(
                  o.subtitle != null ? '${o.title} (${o.subtitle})' : o.title,
                ),
              ),
            )
            .toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Vazgeç'),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.space16,
          0,
          AppTheme.space16,
          AppTheme.space16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTheme.cardTitle),
            if (subtitle != null) ...[
              const SizedBox(height: AppTheme.space4),
              Text(subtitle, style: AppTheme.label),
            ],
            const SizedBox(height: AppTheme.space16),
            ...options.map(
              (o) => Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.space8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  onTap: () => Navigator.of(ctx).pop(o.value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTheme.minTouchTarget,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space16,
                        vertical: AppTheme.space12Value,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgElevated,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusSmall),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          if (o.icon != null) ...[
                            Icon(o.icon, color: AppTheme.accentOrange),
                            const SizedBox(width: AppTheme.space12Value),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  o.title,
                                  style: AppTheme.body.copyWith(
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                if (o.subtitle != null)
                                  Text(o.subtitle!, style: AppTheme.label),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showAdaptiveFormSheet(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  if (isApplePlatform(context)) {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Material(
        color: Colors.transparent,
        child: Container(
          decoration: const BoxDecoration(
            color: AppTheme.bgSurface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusSheet),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: builder(ctx),
            ),
          ),
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: builder(ctx),
      ),
    ),
  );
}

class AdaptiveSwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const AdaptiveSwitchTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      onTap: () => onChanged(!value),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body.copyWith(color: AppTheme.textPrimary),
                  ),
                  if (subtitle != null) Text(subtitle!, style: AppTheme.label),
                ],
              ),
            ),
            const SizedBox(width: AppTheme.space8),
            Switch.adaptive(
              value: value,
              activeTrackColor: AppTheme.accentOrange,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class AdaptiveNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AdaptiveNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class AdaptiveBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final List<AdaptiveNavItem> items;
  final ValueChanged<int> onTap;

  const AdaptiveBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isApplePlatform(context)) {
      return CupertinoTabBar(
        currentIndex: currentIndex,
        onTap: onTap,
        backgroundColor: AppTheme.bgSurface.withValues(alpha: 0.96),
        activeColor: AppTheme.accentOrange,
        inactiveColor: AppTheme.textMuted,
        border: const Border(top: BorderSide(color: AppTheme.borderSubtle)),
        items: items
            .map(
              (item) => BottomNavigationBarItem(
                icon: Icon(item.icon),
                activeIcon: Icon(item.activeIcon),
                label: item.label,
              ),
            )
            .toList(),
      );
    }

    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      destinations: items
          .map(
            (item) => NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.activeIcon),
              label: item.label,
            ),
          )
          .toList(),
    );
  }
}

void showAppMessage(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
