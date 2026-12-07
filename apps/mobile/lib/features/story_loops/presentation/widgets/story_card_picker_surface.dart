import 'story_card_interactive_viewport.dart';

import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_glass_surface.dart';
import '../../../../core/presentation/widgets/app_control_surface.dart';
import '../../../../core/presentation/layout/app_landscape_layout.dart';

const storyCardPickerCornerRadius = 32.0;
const storyCardPanelMargin = 12.0;
const storyCardTypePickerHeight = 64.0;

class StoryCardPickerSurface extends StatelessWidget {
  const StoryCardPickerSurface({
    super.key,
    required this.child,
    this.surfaceKey,
    this.clipChild = true,
    this.isControlSurface = false,
  });

  final Widget child;
  final Key? surfaceKey;
  final bool clipChild;
  final bool isControlSurface;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: isControlSurface
          ? AppControlSurface(
              key: surfaceKey,
              cornerRadius: storyCardPickerCornerRadius,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                child: child,
              ),
            )
          : AppGlassSurface(
              key: surfaceKey,
              cornerRadius: storyCardPickerCornerRadius,
              brightness: Brightness.dark,
              clipChild: clipChild,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                child: child,
              ),
            ),
    );
  }
}

class StoryCardBottomPanel extends StatelessWidget {
  const StoryCardBottomPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final margin = math.max(
      storyCardPanelMargin,
      math.max(media.viewPadding.left, media.viewPadding.right),
    );
    if (AppLandscapeLayout.of(context).isLandscape) {
      final region = storyCardInspectorRect(context);
      return Positioned(
        left: region.left,
        top: region.top + 72,
        bottom: media.size.height - region.bottom,
        width: region.width,
        child: Center(child: SingleChildScrollView(child: child)),
      );
    }
    return Positioned(
      left: margin,
      right: margin,
      bottom: margin,
      child: MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(
            bottom: math.max(0, media.viewPadding.bottom - margin),
          ),
        ),
        child: child,
      ),
    );
  }
}
