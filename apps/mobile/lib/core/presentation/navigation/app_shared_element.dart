// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_motion.dart';

class AppSharedElement extends StatelessWidget {
  const AppSharedElement({
    super.key,
    required this.tag,
    required this.child,
    this.heroKey,
  });
  final Object? tag;
  final Widget child;
  final GlobalKey? heroKey;

  @override
  Widget build(BuildContext context) => tag == null
      ? child
      : Hero(
          key: heroKey,
          tag: tag!,
          createRectTween: (begin, end) => RectTween(begin: begin, end: end),
          flightShuttleBuilder: (context, animation, direction, from, to) =>
              IgnorePointer(
                child: RepaintBoundary(child: (from.widget as Hero).child),
              ),
          child: RepaintBoundary(child: child),
        );
}

class AppSharedElementSource extends StatefulWidget {
  const AppSharedElementSource({super.key, required this.builder});
  final Widget Function(BuildContext context, Object tag) builder;
  @override
  State<AppSharedElementSource> createState() => _AppSharedElementSourceState();
}

class _AppSharedElementSourceState extends State<AppSharedElementSource> {
  final Object _tag = Object();
  @override
  Widget build(BuildContext context) =>
      AppSharedElement(tag: _tag, child: widget.builder(context, _tag));
}

class AppSharedElementRoute<T> extends PageRouteBuilder<T> {
  AppSharedElementRoute({
    required WidgetBuilder builder,
    required bool reducedMotion,
    required String barrierLabel,
  }) : super(
         settings: const RouteSettings(name: 'shared-element-detail'),
         opaque: false,
         barrierDismissible: true,
         barrierLabel: barrierLabel,
         barrierColor: Colors.transparent,
         transitionDuration: reducedMotion
             ? Duration.zero
             : AppMotion.pageDuration,
         reverseTransitionDuration: reducedMotion
             ? Duration.zero
             : AppMotion.pageDuration,
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
         transitionsBuilder: (context, animation, secondaryAnimation, child) =>
             FadeTransition(
               opacity: animation.drive(CurveTween(curve: AppMotion.curve)),
               child: child,
             ),
       );
}
