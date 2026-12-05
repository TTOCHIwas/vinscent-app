// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_motion.dart';

class AppTaskSheetPage<T> extends Page<T> {
  const AppTaskSheetPage({super.key, super.name, required this.child});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => AppTaskSheetRoute<T>(
    settings: this,
    child: child,
    reducedMotion: MediaQuery.disableAnimationsOf(context),
  );
}

class AppTaskSheetRoute<T> extends CupertinoSheetRoute<T> {
  AppTaskSheetRoute({
    required Widget child,
    super.settings,
    this.reducedMotion = false,
  }) : super(
         scrollableBuilder: (context, controller) => PrimaryScrollController(
           controller: controller,
           child: Scaffold(
             backgroundColor: Theme.of(context).scaffoldBackgroundColor,
             body: child,
           ),
         ),
       );

  final bool reducedMotion;

  @override
  Duration get transitionDuration =>
      reducedMotion ? Duration.zero : AppMotion.taskSheetDuration;

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  @override
  bool get enableDrag =>
      !reducedMotion && isCurrent && popDisposition == RoutePopDisposition.pop;
}
