// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'app_glass_surface.dart';

class AppGlassIconButton extends StatelessWidget {
  const AppGlassIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.buttonKey,
    this.selected = false,
    this.brightness = Brightness.dark,
    this.standalone = false,
    this.shareBackdrop = false,
    this.useNativeBackdrop = false,
  });

  final String tooltip;
  final Widget icon;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  final bool selected;
  final Brightness brightness;
  final bool standalone;
  final bool shareBackdrop;
  final bool useNativeBackdrop;

  @override
  Widget build(BuildContext context) {
    final dark = brightness == Brightness.dark;
    final button = IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      isSelected: selected,
      icon: icon,
      color: dark ? Colors.white : AppColors.textPrimary,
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
            return Colors.transparent;
          }
          return active || selected
              ? Color(dark ? 0x1AFFFFFF : 0x0C171717)
              : Colors.transparent;
        }),
      ),
    );
    return standalone
        ? AppGlassSurface(
            brightness: brightness,
            shareBackdrop: shareBackdrop,
            useNativeBackdrop: useNativeBackdrop,
            child: button,
          )
        : button;
  }
}
