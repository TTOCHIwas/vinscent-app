import 'package:flutter/widgets.dart';

class AppTrailingNavigationScope extends InheritedWidget {
  const AppTrailingNavigationScope({
    super.key,
    required this.globalAxisX,
    this.anchorLink,
    this.backRect = Rect.zero,
    this.standaloneBottomClearance = 0,
    required super.child,
  });

  final double? globalAxisX;
  final LayerLink? anchorLink;
  final Rect backRect;
  final double standaloneBottomClearance;

  static AppTrailingNavigationScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTrailingNavigationScope>();

  static double? axisOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppTrailingNavigationScope>()
      ?.globalAxisX;

  @override
  bool updateShouldNotify(AppTrailingNavigationScope oldWidget) =>
      globalAxisX != oldWidget.globalAxisX ||
      anchorLink != oldWidget.anchorLink ||
      backRect != oldWidget.backRect ||
      standaloneBottomClearance != oldWidget.standaloneBottomClearance;
}
