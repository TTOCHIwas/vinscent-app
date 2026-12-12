// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_modal_backdrop.dart';
import 'app_modal_style.dart';
import '../../theme/app_text_styles.dart';

Future<T?> showAppGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = true,
  bool barrierDismissible = true,
  bool isDestructive = false,
  Offset? anchorPoint,
}) {
  return showDialog<T>(
    context: context,
    builder: builder,
    useRootNavigator: useRootNavigator,
    barrierDismissible: barrierDismissible,
    barrierColor: isDestructive
        ? AppModalStyle.destructiveDialogBarrier
        : AppModalStyle.dialogBarrier,
    anchorPoint: anchorPoint,
  );
}

class AppGlassAlertDialog extends AlertDialog {
  const AppGlassAlertDialog({
    super.key,
    super.title,
    super.titlePadding = const EdgeInsets.fromLTRB(24, 28, 24, 0),
    super.titleTextStyle,
    super.content,
    super.contentPadding = const EdgeInsets.fromLTRB(24, 16, 24, 24),
    super.contentTextStyle,
    super.actions,
    super.actionsPadding = const EdgeInsets.fromLTRB(16, 0, 16, 16),
    super.actionsAlignment,
    super.buttonPadding,
    super.backgroundColor,
    super.surfaceTintColor,
    super.shape = AppModalStyle.shape,
    super.clipBehavior,
    super.constraints = AppModalStyle.dialogConstraints,
    super.insetPadding = const EdgeInsets.all(AppModalStyle.dialogInset),
    super.semanticLabel,
    super.scrollable,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        dialogTheme: theme.dialogTheme.copyWith(
          titleTextStyle: AppTextStyles.sectionTitle.copyWith(
            color: theme.colorScheme.onSurface,
          ),
          contentTextStyle: AppTextStyles.homeBody.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
      child: Builder(builder: _buildDialog),
    );
  }

  Widget _buildDialog(BuildContext context) {
    final base = super.build(context);
    if (base is! Dialog) return base;
    final shape = base.shape ?? DialogTheme.of(context).shape;
    final radius = shape is RoundedRectangleBorder
        ? shape.borderRadius.resolve(Directionality.of(context)).topLeft.x
        : AppModalStyle.cornerRadius;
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
      child: AppModalGlassSurface(
        brightness: Theme.of(context).brightness,
        cornerRadius: radius,
        child: base.child ?? const SizedBox.shrink(),
      ),
    );
  }
}
