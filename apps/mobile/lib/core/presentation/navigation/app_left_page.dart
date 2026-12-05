// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

import 'app_motion.dart';

class AppLeftPage<T> extends Page<T> {
  const AppLeftPage({
    super.key,
    super.name,
    required this.child,
    this.enteredInteractively = false,
  });

  final Widget child;
  final bool enteredInteractively;

  @override
  Route<T> createRoute(BuildContext context) => AppLeftPageRoute<T>(
    settings: this,
    builder: (_) => child,
    enteredInteractively: enteredInteractively,
    reducedMotion: MediaQuery.disableAnimationsOf(context),
  );
}

class AppLeftPageRoute<T> extends CupertinoPageRoute<T> {
  AppLeftPageRoute({
    required super.builder,
    super.settings,
    this.enteredInteractively = false,
    this.reducedMotion = false,
  });

  final bool enteredInteractively;
  final bool reducedMotion;

  @override
  Duration get transitionDuration => enteredInteractively || reducedMotion
      ? Duration.zero
      : AppMotion.pageDuration;

  @override
  Duration get reverseTransitionDuration =>
      reducedMotion ? Duration.zero : AppMotion.pageDuration;

  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) => false;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reducedMotion) return child;
    final contentDirection = Directionality.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Builder(
        builder: (transitionContext) => super.buildTransitions(
          transitionContext,
          animation,
          secondaryAnimation,
          Directionality(textDirection: contentDirection, child: child),
        ),
      ),
    );
  }
}
