import 'package:flutter/widgets.dart';

class AppImageRasterScale extends InheritedWidget {
  const AppImageRasterScale({
    super.key,
    required this.scale,
    required super.child,
  }) : assert(scale > 0 && scale < double.infinity);

  final double scale;

  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppImageRasterScale>()
          ?.scale ??
      1;

  @override
  bool updateShouldNotify(AppImageRasterScale oldWidget) =>
      scale != oldWidget.scale;
}
