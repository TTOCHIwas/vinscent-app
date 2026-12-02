import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AppGlassIconButton extends StatelessWidget {
  const AppGlassIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.buttonKey,
    this.selected = false,
    this.brightness = Brightness.dark,
  });

  final String tooltip;
  final Widget icon;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  final bool selected;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final dark = brightness == Brightness.dark;
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: icon,
      color: selected
          ? AppColors.brandAction
          : dark
          ? Colors.white
          : AppColors.textPrimary,
      disabledColor: dark ? Colors.white38 : AppColors.actionDisabledContent,
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.square(48)),
        shape: const WidgetStatePropertyAll(CircleBorder()),
        splashFactory: NoSplash.splashFactory,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          final active =
              states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.focused) ||
              states.contains(WidgetState.hovered);
          if (states.contains(WidgetState.disabled)) {
            return const Color(0x0AFFFFFF);
          }
          if (selected) {
            return AppColors.brandAction.withValues(
              alpha: active ? 0.28 : 0.16,
            );
          }
          return dark
              ? Color(active ? 0x44FFFFFF : 0x20FFFFFF)
              : Color(active ? 0x24171717 : 0x0C171717);
        }),
        side: WidgetStatePropertyAll(
          BorderSide(
            color: selected
                ? AppColors.brandAction.withValues(alpha: 0.6)
                : dark
                ? const Color(0x55FFFFFF)
                : const Color(0xB3FFFFFF),
            width: 0.8,
          ),
        ),
      ),
    );
  }
}
