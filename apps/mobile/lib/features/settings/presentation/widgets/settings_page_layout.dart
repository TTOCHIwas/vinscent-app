// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_page_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import 'settings_group.dart';
import 'settings_page_header.dart';

class SettingsPageLayout extends StatelessWidget {
  const SettingsPageLayout({
    super.key,
    required this.title,
    required this.onBackPressed,
    required this.child,
    this.action,
    this.grouped = false,
  });

  final String title;
  final VoidCallback onBackPressed;
  final Widget child;
  final Widget? action;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    if (SettingsDetailScope.maybeOf(context)) return child;
    return AppPageLayout(
      backgroundColor: grouped
          ? AppColors.settingsBackground
          : AppColors.background,
      scrollsBehindDock: true,
      header: SettingsPageHeader(
        title: title,
        onBackPressed: onBackPressed,
        action: action,
      ),
      child: child,
    );
  }
}

class SettingsDetailList extends StatelessWidget {
  const SettingsDetailList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: ShellFloatingDockScope.pageInsetsOf(
        context,
        insetTrailing: false,
      ),
      itemCount: children.length,
      itemBuilder: (_, index) => children[index],
      separatorBuilder: (_, _) => const SizedBox(height: SettingsGroup.spacing),
    );
  }
}

class SettingsDetailMessage extends StatelessWidget {
  const SettingsDetailMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return SettingsDetailList(
      children: [
        SettingsGroup(
          children: [
            SettingsStatusRow(
              icon: icon,
              title: title,
              subtitle: message,
              actionLabel: onRetry == null ? null : '다시 시도',
              onActionPressed: onRetry,
            ),
          ],
        ),
      ],
    );
  }
}

class SettingsDetailScope extends InheritedWidget {
  const SettingsDetailScope({super.key, required super.child});
  static bool maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsDetailScope>() != null;
  @override
  bool updateShouldNotify(SettingsDetailScope oldWidget) => false;
}
