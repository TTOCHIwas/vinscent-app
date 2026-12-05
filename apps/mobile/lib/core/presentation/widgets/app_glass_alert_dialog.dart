// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_glass_surface.dart';

class AppGlassAlertDialog extends AlertDialog {
  const AppGlassAlertDialog({
    super.key,
    super.title,
    super.titlePadding,
    super.titleTextStyle,
    super.content,
    super.contentPadding,
    super.contentTextStyle,
    super.actions,
    super.actionsPadding,
    super.actionsAlignment,
    super.buttonPadding,
    super.backgroundColor,
    super.surfaceTintColor,
    super.shape,
    super.clipBehavior,
    super.constraints,
    super.insetPadding,
    super.semanticLabel,
    super.scrollable,
  });

  @override
  Widget build(BuildContext context) {
    final base = super.build(context);
    if (base is! Dialog) return base;
    final shape = base.shape ?? DialogTheme.of(context).shape;
    final radius = shape is RoundedRectangleBorder
        ? shape.borderRadius.resolve(Directionality.of(context)).topLeft.x
        : 28.0;
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: base.insetPadding,
      insetAnimationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : base.insetAnimationDuration,
      insetAnimationCurve: base.insetAnimationCurve,
      alignment: base.alignment,
      constraints: base.constraints,
      semanticsRole: base.semanticsRole,
      child: AppGlassSurface(
        brightness: Theme.of(context).brightness,
        cornerRadius: radius,
        child: base.child ?? const SizedBox.shrink(),
      ),
    );
  }
}
