import 'dart:math' as math;

import 'package:flutter/widgets.dart';

abstract final class ShellFloatingDockLayout {
  static const width = 72.0;
  static const height = 196.0;
  static const margin = 12.0;

  static Rect rectFor(
    MediaQueryData media,
    Size size, {
    double topClearance = 0,
    double reservedAbove = 0,
    double extent = height,
  }) {
    final safe = Rect.fromLTRB(
      media.padding.left,
      math.max(media.padding.top, topClearance),
      size.width - media.padding.right,
      size.height - media.padding.bottom,
    );
    final regions =
        DisplayFeatureSubScreen.subScreensInBounds(
              Offset.zero & size,
              DisplayFeatureSubScreen.avoidBounds(media),
            )
            .map((region) => region.intersect(safe).deflate(margin))
            .where((region) => region.width >= width && region.height >= 48)
            .toList();
    if (regions.isEmpty) return Rect.zero;
    final region = regions.reduce(
      (a, b) =>
          b.bottom > a.bottom || (b.bottom == a.bottom && b.right > a.right)
          ? b
          : a,
    );
    final availableHeight = region.height - reservedAbove;
    if (availableHeight < 48) return Rect.zero;
    return Rect.fromLTWH(
      region.right - width,
      region.bottom - math.min(extent, availableHeight),
      width,
      math.min(extent, availableHeight),
    );
  }
}

class ShellFloatingDockScope extends InheritedWidget {
  const ShellFloatingDockScope({
    super.key,
    required this.bottomClearance,
    required this.trailingClearance,
    required super.child,
  });

  final double bottomClearance;
  final double trailingClearance;

  static double bottomOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ShellFloatingDockScope>()
          ?.bottomClearance ??
      0;

  static double trailingOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ShellFloatingDockScope>()
          ?.trailingClearance ??
      0;

  @override
  bool updateShouldNotify(ShellFloatingDockScope oldWidget) =>
      bottomClearance != oldWidget.bottomClearance ||
      trailingClearance != oldWidget.trailingClearance;
}
