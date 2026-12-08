import 'package:flutter/widgets.dart';

class AppTrailingNavigationScope extends InheritedWidget {
  const AppTrailingNavigationScope({
    super.key,
    required this.globalAxisX,
    required super.child,
  });

  final double? globalAxisX;

  static double? axisOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppTrailingNavigationScope>()
      ?.globalAxisX;

  @override
  bool updateShouldNotify(AppTrailingNavigationScope oldWidget) =>
      globalAxisX != oldWidget.globalAxisX;
}
