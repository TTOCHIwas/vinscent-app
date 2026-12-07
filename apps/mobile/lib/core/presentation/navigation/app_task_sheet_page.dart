import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'app_motion.dart';
import '../layout/app_landscape_layout.dart';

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
         scrollableBuilder: (context, _) => Scaffold(
           backgroundColor: Theme.of(context).scaffoldBackgroundColor,
           body: child,
         ),
       );

  final bool reducedMotion;
  final _contentKey = GlobalKey();
  bool _dragging = false;
  bool _requestingDismiss = false;
  bool _pointerCancelled = false;
  int _generation = 0;
  double _height = 1;

  bool get isDismissRequest => _requestingDismiss;

  void finish([T? result]) => navigator!.pop(result);

  @override
  Duration get transitionDuration =>
      reducedMotion ? Duration.zero : AppMotion.taskSheetDuration;

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  @override
  Widget buildContent(BuildContext context) {
    final content = _TaskSheetContent<T>(
      key: _contentKey,
      route: this,
      child: super.buildContent(context),
    );
    if (!AppLandscapeLayout.of(context).isLandscape) return content;
    return LayoutBuilder(
      builder: (context, constraints) {
        final region = AppLandscapeLayout.of(context)
            .safeRegion(constraints.biggest)
            .deflate(16);
        final width = region.width.clamp(0.0, 600.0);
        return Stack(
          children: [
            Positioned(
              right: constraints.maxWidth - region.right,
              top: region.top,
              bottom: constraints.maxHeight - region.bottom,
              width: width,
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(size: Size(width, region.height)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: content,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => CupertinoSheetTransition(
    primaryRouteAnimation: animation,
    secondaryRouteAnimation: secondaryAnimation,
    linearTransition: popGestureInProgress,
    child: child,
  );

  bool _beginDrag() {
    final height = MediaQuery.sizeOf(navigator!.context).height * (1 - topGap);
    if (reducedMotion ||
        !isCurrent ||
        height <= 0 ||
        (!_dragging && !controller!.isCompleted)) {
      return false;
    }
    _generation++;
    _pointerCancelled = false;
    controller!.stop();
    _height = height;
    if (!_dragging) {
      _dragging = true;
      navigator!.didStartUserGesture();
    }
    return true;
  }

  void _updateDrag(double delta) {
    if (_dragging) {
      controller!.value = (controller!.value - delta / _height).clamp(0.0, 1.0);
    }
  }

  Future<void> _endDrag(double velocity, {bool cancelled = false}) async {
    if (!_dragging) return;
    final generation = ++_generation;
    final close =
        !cancelled &&
        !_pointerCancelled &&
        velocity > -650 &&
        (controller!.value < 0.72 || velocity > 650);
    var shouldConfirm = close && popDisposition == RoutePopDisposition.doNotPop;
    var target = close && !shouldConfirm ? 0.0 : 1.0;
    try {
      await controller!
          .animateWith(
            SpringSimulation(
              AppMotion.settleSpring,
              controller!.value,
              target,
              -velocity / _height,
            ),
          )
          .orCancel;
      if (generation != _generation || !isActive) return;
      if (target == 0 && popDisposition == RoutePopDisposition.doNotPop) {
        shouldConfirm = true;
        target = 1;
        await controller!
            .animateTo(
              1,
              duration: AppMotion.pageDuration,
              curve: AppMotion.curve,
            )
            .orCancel;
      }
    } on TickerCanceled {
      return;
    } finally {
      if (generation == _generation && _dragging) {
        _dragging = false;
        navigator?.didStopUserGesture();
      }
    }
    if (!isCurrent || generation != _generation) return;
    if (target == 0) {
      await navigator!.maybePop<T>();
    } else if (shouldConfirm) {
      _requestingDismiss = true;
      onPopInvokedWithResult(false, null);
      _requestingDismiss = false;
    }
  }

  void _cancelPointer() {
    if (!_dragging) return;
    _pointerCancelled = true;
    unawaited(_endDrag(0, cancelled: true));
  }

  @override
  void dispose() {
    if (_dragging) {
      final activeNavigator = navigator;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (activeNavigator?.mounted ?? false) {
          activeNavigator!.didStopUserGesture();
        }
      });
      _dragging = false;
    }
    super.dispose();
  }
}

class _TaskSheetContent<T> extends StatefulWidget {
  const _TaskSheetContent({
    super.key,
    required this.route,
    required this.child,
  });
  final AppTaskSheetRoute<T> route;
  final Widget child;
  @override
  State<_TaskSheetContent<T>> createState() => _TaskSheetContentState<T>();
}

class _TaskSheetContentState<T> extends State<_TaskSheetContent<T>> {
  late final _TaskSheetScrollController _scrollController =
      _TaskSheetScrollController(widget.route);
  bool _tracking = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PrimaryScrollController(
      controller: _scrollController,
      child: Listener(
        onPointerCancel: (_) => widget.route._cancelPointer(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 56,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragStart: (_) =>
                    _tracking = widget.route._beginDrag(),
                onVerticalDragUpdate: (details) {
                  if (_tracking) {
                    widget.route._updateDrag(details.primaryDelta ?? 0);
                  }
                },
                onVerticalDragEnd: (details) {
                  if (_tracking) {
                    unawaited(
                      widget.route._endDrag(details.primaryVelocity ?? 0),
                    );
                  }
                  _tracking = false;
                },
                onVerticalDragCancel: () {
                  if (_tracking) {
                    unawaited(widget.route._endDrag(0, cancelled: true));
                  }
                  _tracking = false;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskSheetScrollController extends ScrollController {
  _TaskSheetScrollController(this.route);
  final AppTaskSheetRoute<dynamic> route;
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _TaskSheetScrollPosition(
    route: route,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _TaskSheetScrollPosition extends ScrollPositionWithSingleContext {
  _TaskSheetScrollPosition({
    required this.route,
    required super.physics,
    required super.context,
    super.oldPosition,
  });
  final AppTaskSheetRoute<dynamic> route;
  bool _draggingSheet = false;

  @override
  void applyUserOffset(double delta) {
    if (_draggingSheet || (pixels <= minScrollExtent && delta > 0)) {
      if (!_draggingSheet) {
        _draggingSheet = route._beginDrag();
      }
      if (_draggingSheet) {
        route._updateDrag(delta);
        return;
      }
    }
    super.applyUserOffset(delta);
  }

  @override
  void goBallistic(double velocity) {
    if (_draggingSheet) {
      _draggingSheet = false;
      unawaited(route._endDrag(-velocity));
      super.goBallistic(0);
      return;
    }
    super.goBallistic(velocity);
  }
}
