// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/navigation/app_motion.dart';

class CalendarWeekAlignment extends ImplicitlyAnimatedWidget {
  const CalendarWeekAlignment({
    super.key,
    required this.row,
    required this.rowPitch,
    required this.collapseProgress,
    required this.child,
    required bool reducedMotion,
  }) : super(
         duration: reducedMotion ? Duration.zero : AppMotion.stepDuration,
         curve: AppMotion.curve,
       );
  final double row;
  final double rowPitch;
  final double collapseProgress;
  final Widget child;
  @override
  AnimatedWidgetBaseState<CalendarWeekAlignment> createState() =>
      _CalendarWeekAlignmentState();
}

class _CalendarWeekAlignmentState
    extends AnimatedWidgetBaseState<CalendarWeekAlignment> {
  Tween<double>? _row;
  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _row = visitor(
      _row,
      widget.row,
      (value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(
      0,
      -_row!.evaluate(animation) * widget.rowPitch * widget.collapseProgress,
    ),
    child: widget.child,
  );
}
