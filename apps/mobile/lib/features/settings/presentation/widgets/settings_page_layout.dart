// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_page_layout.dart';
import '../../../../core/theme/app_colors.dart';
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

class SettingsDetailScope extends InheritedWidget {
  const SettingsDetailScope({super.key, required super.child});
  static bool maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsDetailScope>() != null;
  @override
  bool updateShouldNotify(SettingsDetailScope oldWidget) => false;
}
