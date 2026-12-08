// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../layout/app_landscape_layout.dart';
import 'app_back_button.dart';
import 'app_glass_surface.dart';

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
      return SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 24),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      style: AppTextStyles.pageTitle,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
              if (action case final action?) ...[
                action,
                if (leadingWidget != null) const SizedBox(width: 12),
              ],
              if (leadingWidget != null)
                SizedBox.square(
                  dimension: 48,
                  child: AppGlassSurface(child: leadingWidget),
                ),
            ],
          ),
        ),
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
