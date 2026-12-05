// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_glass_selection.dart';

class StoryCardEditorIconButton extends StatelessWidget {
  const StoryCardEditorIconButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.icon,
    this.iconWidget,
    this.isSelected = false,
  }) : assert(icon != null || iconWidget != null),
       assert(icon == null || iconWidget == null);

  final String tooltip;
  final IconData? icon;
  final Widget? iconWidget;
  final VoidCallback? onPressed;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: AppGlassSelectionButton(
        label: tooltip,
        selected: isSelected,
        onPressed: onPressed,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: IconTheme(
              data: IconThemeData(
                color: onPressed == null ? Colors.white38 : Colors.white,
                size: 24,
              ),
              child: iconWidget ?? Icon(icon),
            ),
          ),
        ),
      ),
    );
  }
}
