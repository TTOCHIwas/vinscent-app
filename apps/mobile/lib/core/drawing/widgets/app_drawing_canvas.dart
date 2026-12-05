// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app_drawing.dart';
import '../app_drawing_painter.dart';

class AppDrawingCanvas extends StatefulWidget {
  const AppDrawingCanvas({
    super.key,
    required this.strokes,
    required this.isReadOnly,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
    this.expand = false,
  });

  final List<AppDrawingStroke> strokes;
  final bool isReadOnly;
  final ValueChanged<AppDrawingPoint> onStrokeStart;
  final ValueChanged<AppDrawingPoint> onStrokeUpdate;
  final VoidCallback onStrokeEnd;
  final bool expand;

  @override
  State<AppDrawingCanvas> createState() => _AppDrawingCanvasState();
}

class _AppDrawingCanvasState extends State<AppDrawingCanvas> {
  int? _activePointer;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = widget.expand
            ? constraints.biggest
            : Size.square(constraints.biggest.shortestSide);

        return Center(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: widget.isReadOnly
                ? null
                : (event) => _startStroke(event, size),
            onPointerMove: widget.isReadOnly
                ? null
                : (event) => _updateStroke(event, size),
            onPointerUp: widget.isReadOnly ? null : _endStroke,
            onPointerCancel: widget.isReadOnly ? null : _endStroke,
            child: CustomPaint(
              size: size,
              painter: AppDrawingPainter(strokes: widget.strokes),
            ),
          ),
        );
      },
    );
  }

  void _startStroke(PointerDownEvent event, Size size) {
    if (_activePointer != null) {
      return;
    }

    setState(() {
      _activePointer = event.pointer;
    });
    widget.onStrokeStart(_normalize(event.localPosition, size));
  }

  void _updateStroke(PointerMoveEvent event, Size size) {
    if (_activePointer != event.pointer) {
      return;
    }

    widget.onStrokeUpdate(_normalize(event.localPosition, size));
  }

  void _endStroke(PointerEvent event) {
    if (_activePointer != event.pointer) {
      return;
    }

    widget.onStrokeEnd();
    if (mounted) {
      setState(() {
        _activePointer = null;
      });
    }
  }

  AppDrawingPoint _normalize(Offset position, Size size) {
    return AppDrawingPoint(
      x: (position.dx / size.width).clamp(0.0, 1.0),
      y: (position.dy / size.height).clamp(0.0, 1.0),
    );
  }
}
