// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_glass_selection.dart';
import 'story_card_editor_style.dart';

class StoryCardEditorPicker extends StatelessWidget {
  const StoryCardEditorPicker({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 432),
            child: child,
          ),
        ),
      ),
    );
  }
}

class StoryCardEditorChoice extends StatelessWidget {
  const StoryCardEditorChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.semanticsLabel,
    this.iconBuilder,
  });

  final String label;
  final String? semanticsLabel;
  final bool selected;
  final VoidCallback onPressed;
  final Widget Function(Color color)? iconBuilder;

  @override
  Widget build(BuildContext context) {
    final color = selected || MediaQuery.highContrastOf(context)
        ? Colors.white
        : const Color(0xFFB3B3B3);
    return AppGlassSelectionButton(
      label: semanticsLabel ?? label,
      selected: selected,
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (iconBuilder != null) ...[
              iconBuilder!(color),
              const SizedBox(height: 4),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: color,
                    fontSize: iconBuilder == null ? 14 : 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    height: 1.25,
                    letterSpacing: 0,
                    shadows: storyCardEditorControlShadows,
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
