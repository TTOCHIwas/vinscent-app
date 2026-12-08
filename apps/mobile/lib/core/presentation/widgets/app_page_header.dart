import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../layout/app_landscape_layout.dart';
import '../layout/app_trailing_navigation_scope.dart';
import 'app_back_button.dart';
import 'app_glass_surface.dart';
import 'app_trailing_navigation.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.onBackPressed,
    this.leading,
    this.action,
    this.titleStyle = AppTextStyles.shellTitle,
    this.adaptToLandscape = true,
  }) : assert(onBackPressed == null || leading == null);

  final String title;
  final VoidCallback? onBackPressed;
  final Widget? leading;
  final Widget? action;
  final TextStyle titleStyle;
  final bool adaptToLandscape;

  @override
  Widget build(BuildContext context) {
    final leadingWidget =
        leading ??
        switch (onBackPressed) {
          final onBackPressed? => AppBackButton(
            onPressed: onBackPressed,
            color: AppColors.textPrimary,
          ),
          null => null,
        };

    if (adaptToLandscape && AppLandscapeLayout.of(context).isLandscape) {
      return _LandscapePageHeader(
        title: title,
        navigation: leadingWidget,
        action: action,
      );
    }

    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (leadingWidget != null)
              Align(alignment: Alignment.centerLeft, child: leadingWidget),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: leadingWidget != null || action != null ? 48 : 0,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(title, style: titleStyle, maxLines: 1),
              ),
            ),
            if (action case final action?)
              Align(alignment: Alignment.centerRight, child: action),
          ],
        ),
      ),
    );
  }
}

class _LandscapePageHeader extends StatefulWidget {
  const _LandscapePageHeader({
    required this.title,
    this.navigation,
    this.action,
  });

  final String title;
  final Widget? navigation;
  final Widget? action;

  @override
  State<_LandscapePageHeader> createState() => _LandscapePageHeaderState();
}

class _LandscapePageHeaderState extends State<_LandscapePageHeader> {
  Offset _origin = Offset.zero;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: LayoutBuilder(
      builder: (context, constraints) {
        var trailingPadding = 24.0;
        final layout = AppLandscapeLayout.of(context);
        if (layout.features.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final box = this.context.findRenderObject();
            if (box is RenderBox && box.hasSize) {
              final origin = box.localToGlobal(Offset.zero);
              if (origin != _origin) setState(() => _origin = origin);
            }
          });
          final safe = AppLandscapeLayout(
            viewport: layout.viewport,
            features: layout.features,
            origin: _origin,
          ).safeRegion(constraints.biggest);
          final axis =
              AppTrailingNavigationScope.axisOf(context) ??
              _origin.dx + safe.right - 48;
          trailingPadding = math.max(
            24,
            constraints.maxWidth - (axis - _origin.dx) - 24,
          );
        }
        final floating =
            widget.navigation != null &&
            AppTrailingNavigation.canFloatOf(context);
        final header = Padding(
          padding: EdgeInsets.only(left: 20, right: trailingPadding),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.title,
                      style: AppTextStyles.pageTitle,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
              if (widget.action case final action?) ...[
                action,
                if (widget.navigation != null && !floating)
                  const SizedBox(width: 12),
              ],
              if (!floating)
                if (widget.navigation case final navigation?)
                  SizedBox.square(
                    dimension: 48,
                    child: AppGlassSurface(child: navigation),
                  ),
            ],
          ),
        );
        return floating
            ? AppTrailingNavigation(
                navigation: widget.navigation!,
                child: header,
              )
            : header;
      },
    ),
  );
}
