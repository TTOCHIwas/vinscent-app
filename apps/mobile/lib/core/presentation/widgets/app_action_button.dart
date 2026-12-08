// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import 'app_action_tone.dart';

class AppActionButton extends StatelessWidget {
  const AppActionButton({
    super.key,
    required this.label,
    required this.enabled,
    required this.onPressed,
    this.isLoading = false,
    this.tone = AppActionTone.neutral,
    this.cornerRadius = 10,
    this.trailing,
  }) : assert(cornerRadius >= 0);

  final String label;
  final bool enabled;
  final bool isLoading;
  final AppActionTone tone;
  final double cornerRadius;
  final Widget? trailing;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isEnabled = enabled && !isLoading && onPressed != null;
    final isSecondary = tone == AppActionTone.secondary;
    final activeBackgroundColor = switch (tone) {
      AppActionTone.neutral => AppColors.actionPrimary,
      AppActionTone.brand => AppColors.brandAction,
      AppActionTone.secondary => AppColors.background,
    };
    final activeContentColor = switch (tone) {
      AppActionTone.neutral => AppColors.textInverse,
      AppActionTone.brand => AppColors.onBrandAction,
      AppActionTone.secondary => AppColors.textPrimary,
    };
    final backgroundColor = isSecondary || isEnabled
        ? activeBackgroundColor
        : AppColors.actionDisabled;
    final contentColor = isSecondary || isEnabled
        ? activeContentColor
        : AppColors.actionDisabledContent;
    final caption = Text(
      label,
      style: AppTextStyles.onboardingButton.copyWith(color: contentColor),
    );
    final content = trailing == null
        ? caption
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(child: caption),
                const SizedBox(width: 12),
                IconTheme(
                  data: IconThemeData(color: contentColor, size: 24),
                  child: trailing!,
                ),
              ],
            ),
          );

    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Material(
          color: backgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cornerRadius),
            side: isSecondary
                ? const BorderSide(color: AppColors.wireframeBorder)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: isEnabled ? onPressed : null,
            borderRadius: BorderRadius.circular(cornerRadius),
            overlayColor: tone == AppActionTone.brand
                ? const WidgetStatePropertyAll(AppColors.brandPressed)
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                heightFactor: 1,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Visibility(
                      visible: !isLoading,
                      maintainState: true,
                      maintainAnimation: true,
                      maintainSize: true,
                      child: content,
                    ),
                    if (isLoading)
                      SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: contentColor,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
