import 'package:flutter/animation.dart';

abstract final class AppMotion {
  static const pageDuration = Duration(milliseconds: 400);
  static const taskSheetDuration = Duration(milliseconds: 500);
  static const stepDuration = Duration(milliseconds: 240);
  static const settleSpring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 40,
  );
  static const curve = Curves.easeOutCubic;
}
