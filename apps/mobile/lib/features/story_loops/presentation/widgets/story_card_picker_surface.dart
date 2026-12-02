import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/app_glass_surface.dart';

const storyCardPickerMaxWidth = 360.0;
const storyCardPickerDividerColor = Color(0x33FFFFFF);
const storyCardPickerCornerRadius = 32.0;

class StoryCardPickerSurface extends StatelessWidget {
  const StoryCardPickerSurface({
    super.key,
    required this.child,
    this.surfaceKey,
    this.color,
  });

  final Widget child;
  final Key? surfaceKey;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: storyCardPickerMaxWidth),
        child: AppGlassSurface(
          cornerRadius: storyCardPickerCornerRadius,
          brightness: Brightness.dark,
          child: DecoratedBox(
            key: surfaceKey,
            decoration: BoxDecoration(
              color: color ?? Colors.transparent,
              borderRadius: const BorderRadius.all(
                Radius.circular(storyCardPickerCornerRadius),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
