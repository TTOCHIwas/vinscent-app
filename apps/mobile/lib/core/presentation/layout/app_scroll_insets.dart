import 'dart:math' as math;

import 'package:flutter/widgets.dart';

class AppScrollInsets extends InheritedWidget {
  const AppScrollInsets({
    super.key,
    required this.bottom,
    required super.child,
  });

  final double bottom;

  static EdgeInsets paddingOf(
    BuildContext context, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final bottom =
        context.dependOnInheritedWidgetOfExactType<AppScrollInsets>()?.bottom ??
        0;
    return padding.copyWith(bottom: math.max(padding.bottom, bottom));
  }

  @override
  bool updateShouldNotify(AppScrollInsets oldWidget) =>
      bottom != oldWidget.bottom;
}
