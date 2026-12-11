import 'dart:math' as math;

import 'package:flutter/widgets.dart';

class AppPortraitLayout {
  const AppPortraitLayout(this.viewport);

  factory AppPortraitLayout.of(BuildContext context) =>
      AppPortraitLayout(MediaQuery.sizeOf(context));

  final Size viewport;

  bool get isTablet =>
      viewport.width >= 600 && viewport.height > viewport.width;

  double get pageMaxWidth => 960;

  double get cardPairWidth => contentWidth(360, maximum: 720);

  double get calendarDetailWidth => contentWidth(520);

  double get calendarSingleCardWidth =>
      math.min(calendarDetailWidth * .72, 420);

  double contentWidth(double phoneWidth, {double maximum = 840}) => isTablet
      ? math.max(phoneWidth, math.min(viewport.width - 64, maximum))
      : phoneWidth;

  double characterExtent(double phoneExtent) => isTablet
      ? phoneExtent * (viewport.width / 600).clamp(1.2, 1.5)
      : phoneExtent;

  double get homeContentWidth => contentWidth(360, maximum: 720);

  double get homeCardWidth =>
      isTablet ? math.min(288, (homeContentWidth - 16) / 2) : 152;

  double get homeControlSize =>
      isTablet ? (viewport.width * .44).clamp(280, 380) : 250;
}

class AppPortraitContent extends StatelessWidget {
  const AppPortraitContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final layout = AppPortraitLayout.of(context);
    if (!layout.isTablet) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: layout.pageMaxWidth),
        child: child,
      ),
    );
  }
}

class AppPortraitSections extends StatelessWidget {
  const AppPortraitSections({
    super.key,
    required this.children,
    this.spacing = 24,
  });

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns =
          AppPortraitLayout.of(context).isTablet &&
              constraints.maxWidth >= 640 &&
              MediaQuery.textScalerOf(context).scale(1) <= 1.3
          ? 2
          : 1;
      final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class AppPortraitSectionList extends StatelessWidget {
  const AppPortraitSectionList({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.spacing = 24,
  });

  final List<Widget> children;
  final EdgeInsets padding;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (AppPortraitLayout.of(context).isTablet) {
      return ListView(
        padding: padding,
        children: [AppPortraitSections(spacing: spacing, children: children)],
      );
    }
    return ListView.separated(
      padding: padding,
      itemCount: children.length,
      itemBuilder: (_, index) => children[index],
      separatorBuilder: (_, _) => SizedBox(height: spacing),
    );
  }
}
