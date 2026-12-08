// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../layout/app_portrait_layout.dart';
import '../layout/app_landscape_layout.dart';
import '../layout/app_trailing_navigation_scope.dart';

class AppPageLayout extends StatelessWidget {
  const AppPageLayout({
    super.key,
    required this.header,
    required this.child,
    this.bodyPadding = const EdgeInsets.fromLTRB(20, 16, 20, 24),
  });

  final Widget header;
  final Widget child;
  final EdgeInsetsGeometry bodyPadding;

  @override
  Widget build(BuildContext context) {
    final layout = AppPortraitLayout.of(context);
    final padding = bodyPadding.resolve(Directionality.of(context));
    final basePadding = layout.isTablet
        ? padding.copyWith(left: 32, right: 32)
        : padding;
    final navigationClearance =
        AppTrailingNavigationScope.maybeOf(context)
            ?.standaloneBottomClearance ??
        0;
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            header,
            Expanded(
              child: AppLandscapeContent(
                child: AppPortraitContent(
                  child: Padding(
                    padding: basePadding.copyWith(
                      bottom: basePadding.bottom + navigationClearance,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
