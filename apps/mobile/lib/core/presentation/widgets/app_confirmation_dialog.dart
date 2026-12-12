import '../navigation/app_presentation_anchor.dart';

import 'package:vinscent/core/presentation/widgets/app_glass_alert_dialog.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_text_styles.dart';
import '../../theme/app_theme.dart';
import 'word_boundary_text.dart';
import 'app_modal_style.dart';

class AppConfirmationOption {
  const AppConfirmationOption({
    required this.label,
    required this.onPressed,
    this.isDestructive = false,
    this.buttonKey,
    this.dividerKey,
  });
  final String label;
  final VoidCallback onPressed;
  final bool isDestructive;
  final Key? buttonKey;
  final Key? dividerKey;
}

Future<bool> showAppConfirmationDialog({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  String? message,
  String cancelLabel = '취소',
  bool isDestructive = true,
  Brightness? brightness,
}) async {
  final result = await showAppGlassDialog<bool>(
    context: context,
    useRootNavigator: true,
    anchorPoint: appPresentationAnchor(context),
    barrierDismissible: true,
    isDestructive: isDestructive,
    builder: (context) => Theme(
      data: brightness == null || brightness == Theme.of(context).brightness
          ? Theme.of(context)
          : brightness == Brightness.dark
          ? AppTheme.dark
          : AppTheme.light,
      child: AppConfirmationDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        isDestructive: isDestructive,
      ),
    ),
  );
  return result == true;
}

class AppConfirmationDialog extends StatelessWidget {
  const AppConfirmationDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.isDestructive,
    this.message,
  }) : options = null,
       dialogKey = const Key('app-confirmation-dialog');

  const AppConfirmationDialog.choices({
    super.key,
    required this.title,
    required List<AppConfirmationOption> this.options,
    this.message,
    this.dialogKey = const Key('app-confirmation-dialog'),
  }) : assert(options.length > 0),
       confirmLabel = '',
       cancelLabel = '',
       isDestructive = false;

  final String title;
  final String? message;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDestructive;
  final List<AppConfirmationOption>? options;
  final Key dialogKey;

  static const _screenInset = AppModalStyle.dialogInset;
  static const _horizontalInset = 24.0;
  static const _maximumWidth = AppModalStyle.dialogMaxWidth;
  static const _dividerHeight = 1.0;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = Theme.of(context).colorScheme.onSurface;
    final actions =
        options ??
        [
          AppConfirmationOption(
            label: confirmLabel,
            isDestructive: isDestructive,
            buttonKey: const Key('app-confirmation-confirm'),
            dividerKey: const Key('app-confirmation-divider-before-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
          AppConfirmationOption(
            label: cancelLabel,
            buttonKey: const Key('app-confirmation-cancel'),
            dividerKey: const Key('app-confirmation-divider-before-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth =
            (constraints.maxWidth -
                    MediaQuery.viewInsetsOf(context).horizontal -
                    _screenInset * 2)
                .clamp(0.0, _maximumWidth);
        final maxTextWidth = (maxWidth - _horizontalInset * 2).clamp(
          0.0,
          _maximumWidth,
        );
        final message = this.message;

        return AppGlassAlertDialog(
          key: dialogKey,
          surfaceTintColor: Colors.transparent,
          shape: AppModalStyle.shape,
          clipBehavior: Clip.antiAlias,
          constraints: BoxConstraints.tightFor(width: maxWidth),
          insetPadding: const EdgeInsets.all(_screenInset),
          contentPadding: EdgeInsets.zero,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                fit: FlexFit.loose,
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      _horizontalInset,
                      28,
                      _horizontalInset,
                      24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ConfirmationText(
                          title,
                          maxWidth: maxTextWidth,
                          style: AppTextStyles.sectionTitle.copyWith(
                            color: foregroundColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (message != null) ...[
                          const SizedBox(height: 8),
                          _ConfirmationText(
                            message,
                            maxWidth: maxTextWidth,
                            style: AppTextStyles.homeBody.copyWith(
                              color: foregroundColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              for (final action in actions) ...[
                _ConfirmationDivider(dividerKey: action.dividerKey),
                _ConfirmationAction(
                  buttonKey: action.buttonKey,
                  label: action.label,
                  color: action.isDestructive
                      ? Theme.of(context).colorScheme.error
                      : foregroundColor,
                  onPressed: action.onPressed,
                  maxTextWidth: maxTextWidth,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ConfirmationDivider extends StatelessWidget {
  const _ConfirmationDivider({required this.dividerKey});

  final Key? dividerKey;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      key: dividerKey,
      color: Theme.of(context).colorScheme.outlineVariant,
      child: const SizedBox(height: AppConfirmationDialog._dividerHeight),
    );
  }
}

class _ConfirmationAction extends StatelessWidget {
  const _ConfirmationAction({
    required this.buttonKey,
    required this.label,
    required this.color,
    required this.onPressed,
    required this.maxTextWidth,
  });

  final Key? buttonKey;
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final double maxTextWidth;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: buttonKey,
      style: TextButton.styleFrom(
        foregroundColor: color,
        textStyle: AppTextStyles.homeBodyMedium,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(
          horizontal: AppConfirmationDialog._horizontalInset,
          vertical: 16,
        ),
        shape: const RoundedRectangleBorder(),
      ),
      onPressed: onPressed,
      child: _ConfirmationText(
        label,
        maxWidth: maxTextWidth,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _ConfirmationText extends StatelessWidget {
  const _ConfirmationText(
    this.text, {
    required this.maxWidth,
    this.style,
    this.textAlign,
  });

  final String text;
  final double maxWidth;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final resolvedStyle = DefaultTextStyle.of(context).style.merge(style);
    // Resolve word wrapping before the dialog's intrinsic layout.
    final displayText = keepWordsTogether(
      text,
      maxTextWidth: maxWidth,
      style: resolvedStyle,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    return Text(
      displayText,
      style: resolvedStyle,
      textAlign: textAlign,
      semanticsLabel: text,
    );
  }
}
