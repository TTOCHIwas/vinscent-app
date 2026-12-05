import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'app_motion.dart';

class AppPageEntrance {
  AppPageEntrance._(Widget child)
    : child = KeyedSubtree(key: GlobalKey(), child: child);

  final Widget child;
}

class AppInteractivePageEntrance extends StatefulWidget {
  const AppInteractivePageEntrance({
    super.key,
    required this.enabled,
    required this.pageBuilder,
    required this.onCommit,
    required this.child,
  });

  final bool enabled;
  final WidgetBuilder pageBuilder;
  final ValueChanged<AppPageEntrance> onCommit;
  final Widget child;

  @override
  State<AppInteractivePageEntrance> createState() =>
      _AppInteractivePageEntranceState();
}

class _AppInteractivePageEntranceState extends State<AppInteractivePageEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(vsync: this);
  AppPageEntrance? _entrance;
  OverlayEntry? _overlay;
  double _distance = 0;
  double _width = 1;
  bool _dragging = false;

  @override
  void didUpdateWidget(covariant AppInteractivePageEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _dragging = false;
      unawaited(_settle(open: false, velocity: 0));
    }
  }

  @override
  void dispose() {
    _removeOverlay();
    _progress.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay?.dispose();
    _overlay = null;
    _entrance = null;
  }

  void _start(DragStartDetails details) {
    _progress.stop();
    _width = MediaQuery.sizeOf(context).width;
    _distance = _progress.value * _width;
    _dragging = true;
  }

  void _update(DragUpdateDetails details) {
    if (!_dragging) return;
    _distance = (_distance + (details.primaryDelta ?? 0)).clamp(0.0, _width);
    if (_distance > 0 && _overlay == null) {
      final entrance = AppPageEntrance._(Builder(builder: widget.pageBuilder));
      _entrance = entrance;
      _overlay = OverlayEntry(
        builder: (context) => Positioned.fill(
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _progress,
                child: RepaintBoundary(child: entrance.child),
                builder: (context, child) => FractionalTranslation(
                  translation: Offset(_progress.value - 1, 0),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
      Overlay.of(context, rootOverlay: true).insert(_overlay!);
    }
    _progress.value = _distance / _width;
  }

  void _end(DragEndDetails details) {
    if (!_dragging) return;
    _dragging = false;
    final velocity = details.primaryVelocity ?? 0;
    final open =
        widget.enabled &&
        (velocity < -650
            ? false
            : _distance >= 72 || (_distance >= 24 && velocity >= 650));
    unawaited(_settle(open: open, velocity: velocity / _width));
  }

  Future<void> _settle({required bool open, required double velocity}) async {
    if (_entrance == null) return;
    try {
      if (MediaQuery.disableAnimationsOf(context)) {
        _progress.value = open ? 1 : 0;
      } else {
        await _progress
            .animateWith(
              SpringSimulation(
                AppMotion.settleSpring,
                _progress.value,
                open ? 1 : 0,
                velocity,
              ),
            )
            .orCancel;
      }
    } on TickerCanceled {
      return;
    }
    if (!mounted || _dragging) return;
    final entrance = _entrance;
    _removeOverlay();
    _progress.value = 0;
    if (open && widget.enabled && entrance != null) {
      widget.onCommit(entrance);
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerCancel: (_) {
      _dragging = false;
      unawaited(_settle(open: false, velocity: 0));
    },
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: widget.enabled ? _start : null,
      onHorizontalDragUpdate: widget.enabled ? _update : null,
      onHorizontalDragEnd: widget.enabled ? _end : null,
      onHorizontalDragCancel: widget.enabled
          ? () {
              _dragging = false;
              unawaited(_settle(open: false, velocity: 0));
            }
          : null,
      child: widget.child,
    ),
  );
}
