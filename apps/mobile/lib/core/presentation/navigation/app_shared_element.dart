// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_motion.dart';

class AppSharedElement extends StatelessWidget {
  const AppSharedElement({
    super.key,
    required this.tag,
    required this.child,
    this.heroKey,
    this.rotation = 0,
    this.flightChild,
  });
  final Object? tag;
  final Widget child;
  final GlobalKey? heroKey;
  final double rotation;
  final Widget? flightChild;

  @override
  Widget build(BuildContext context) => tag == null
      ? child
      : Hero(
          key: heroKey,
          tag: tag!,
          createRectTween: (begin, end) => RectTween(begin: begin, end: end),
          flightShuttleBuilder: (context, animation, direction, from, to) {
            final start = (from.widget as Hero).child as _SharedElementVisual;
            final end = (to.widget as Hero).child as _SharedElementVisual;
            return IgnorePointer(
              child: AnimatedBuilder(
                animation: animation,
                child: RepaintBoundary(child: start.flightChild ?? start.child),
                builder: (context, child) {
                  final progress = direction == HeroFlightDirection.push
                      ? animation.value
                      : 1 - animation.value;
                  return Transform.rotate(
                    angle:
                        start.rotation +
                        (end.rotation - start.rotation) * progress,
                    child: child,
                  );
                },
              ),
            );
          },
          child: _SharedElementVisual(
            rotation: rotation,
            flightChild: flightChild,
            child: child,
          ),
        );
}

class _SharedElementVisual extends StatelessWidget {
  const _SharedElementVisual({
    required this.rotation,
    required this.child,
    this.flightChild,
  });
  final double rotation;
  final Widget child;
  final Widget? flightChild;
  @override
  Widget build(BuildContext context) {
    final visual = RepaintBoundary(child: child);
    return rotation == 0
        ? visual
        : Transform.rotate(angle: rotation, child: visual);
  }
}

class AppSharedElementSource extends StatefulWidget {
  const AppSharedElementSource({
    super.key,
    required this.builder,
    this.rotation = 0,
  });
  final Widget Function(BuildContext context, Object tag) builder;
  final double rotation;
  @override
  State<AppSharedElementSource> createState() => _AppSharedElementSourceState();
}

class _AppSharedElementSourceState extends State<AppSharedElementSource> {
  final Object _tag = Object();
  @override
  Widget build(BuildContext context) => AppSharedElement(
    tag: _tag,
    rotation: widget.rotation,
    child: widget.builder(context, _tag),
  );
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
             child,
       );
}
