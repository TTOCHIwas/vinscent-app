import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/shell_navigation_guard.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

enum _ShellRootBackAction { confirmExit, returnHome }

class ShellRootBackScope extends ConsumerStatefulWidget {
  const ShellRootBackScope.home({super.key, required this.child})
    : _action = _ShellRootBackAction.confirmExit;

  const ShellRootBackScope.secondaryTab({super.key, required this.child})
    : _action = _ShellRootBackAction.returnHome;

  static const exitConfirmationMessage = '종료하려면 다시 누르세요.';
  static const exitConfirmationWindow = Duration(seconds: 2);
  static const _exitToastHorizontalPadding = 12.0;
  static const _exitToastTextStyle = TextStyle(
    color: AppColors.textInverse,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    letterSpacing: 14 * AppTypography.letterSpacingRatio,
  );

  final Widget child;
  final _ShellRootBackAction _action;

  @override
  ConsumerState<ShellRootBackScope> createState() => _ShellRootBackScopeState();
}

class _ShellRootBackScopeState extends ConsumerState<ShellRootBackScope> {
  Timer? _exitConfirmationTimer;
  bool _exitConfirmationActive = false;

  @override
  void dispose() {
    _exitConfirmationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }

        switch (widget._action) {
          case _ShellRootBackAction.confirmExit:
            _handleExitRequest();
          case _ShellRootBackAction.returnHome:
            final location = GoRouterState.of(context).uri.path;
            if (await ref.read(shellNavigationGuardProvider).allows(location) &&
                context.mounted) {
              context.go('/home');
            }
        }
      },
      child: widget.child,
    );
  }

  void _handleExitRequest() {
    final messenger = ScaffoldMessenger.of(context);
    if (_exitConfirmationActive) {
      _resetExitConfirmation();
      messenger.hideCurrentSnackBar();
      unawaited(SystemNavigator.pop());
      return;
    }

    _exitConfirmationActive = true;
    _exitConfirmationTimer?.cancel();
    _exitConfirmationTimer = Timer(
      ShellRootBackScope.exitConfirmationWindow,
      _resetExitConfirmation,
    );
    final textStyle = DefaultTextStyle.of(context).style
        .merge(ShellRootBackScope._exitToastTextStyle);
    final textPainter = TextPainter(
      text: TextSpan(
        text: ShellRootBackScope.exitConfirmationMessage,
        style: textStyle,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
    )..layout();
    final textWidth = textPainter.width;
    textPainter.dispose();
    final maximumToastWidth = math.max(
      0.0,
      MediaQuery.sizeOf(context).width - 48.0,
    );
    final toastWidth = math.min(
      maximumToastWidth,
      textWidth + ShellRootBackScope._exitToastHorizontalPadding * 2,
    );
    final exitText = Text(
      ShellRootBackScope.exitConfirmationMessage,
      maxLines: 1,
      softWrap: false,
      textAlign: TextAlign.center,
      style: textStyle,
    );
    final content =
        textWidth <=
            maximumToastWidth -
                ShellRootBackScope._exitToastHorizontalPadding * 2
        ? exitText
        : FittedBox(fit: BoxFit.scaleDown, child: exitText);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          width: toastWidth,
          padding: const EdgeInsets.symmetric(
            horizontal: ShellRootBackScope._exitToastHorizontalPadding,
            vertical: 12,
          ),
          backgroundColor: Colors.black,
          elevation: 4,
          shape: const StadiumBorder(),
          content: content,
          duration: ShellRootBackScope.exitConfirmationWindow,
        ),
      );
  }

  void _resetExitConfirmation() {
    _exitConfirmationTimer?.cancel();
    _exitConfirmationTimer = null;
    _exitConfirmationActive = false;
  }
}
