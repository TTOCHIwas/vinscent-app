// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/drawing/app_drawing.dart';
import '../../../../core/drawing/app_drawing_controller.dart';
import '../../../../core/drawing/app_drawing_painter.dart';
import '../../../../core/drawing/app_drawing_style.dart';
import '../../../../core/theme/app_colors.dart';

class WaitingDoodlePad extends StatefulWidget {
  const WaitingDoodlePad({
    required this.onPrevious,
    required this.onNext,
    required this.onInteractionChanged,
    super.key,
  });

  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<bool> onInteractionChanged;

  @override
  State<WaitingDoodlePad> createState() => _WaitingDoodlePadState();
}

class _WaitingDoodlePadState extends State<WaitingDoodlePad> {
  final _drawing = AppDrawingController()
    ..selectColor(Colors.black)
    ..selectStrokeWidth(AppDrawingStyle.thinStrokeWidth);
  int? _pointer;
  Offset _start = Offset.zero;
  Duration _startedAt = Duration.zero;
  bool _drawingStroke = false;

  AppDrawingPoint _point(Offset offset, Size size) => AppDrawingPoint(
    x: (offset.dx / size.width).clamp(0.0, 1.0),
    y: (offset.dy / size.height).clamp(0.0, 1.0),
  );

  void _startPointer(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _start = event.localPosition;
    _startedAt = event.timeStamp;
    widget.onInteractionChanged(true);
  }

  void _movePointer(PointerMoveEvent event, Size size) {
    if (event.pointer != _pointer) return;
    if (!_drawingStroke) {
      if ((event.localPosition - _start).distance < 8) return;
      _drawingStroke = true;
      _drawing.startStroke(_point(_start, size));
    }
    _drawing.updateStroke(_point(event.localPosition, size));
  }

  void _finishPointer(PointerEvent event, Size size) {
    if (event.pointer != _pointer) return;
    final tapped =
        !_drawingStroke &&
        event is PointerUpEvent &&
        event.timeStamp - _startedAt < const Duration(milliseconds: 350);
    if (_drawingStroke) _drawing.endStroke();
    _pointer = null;
    _drawingStroke = false;
    if (tapped) {
      if (event.localPosition.dx < size.width / 2) {
        widget.onPrevious();
      } else {
        widget.onNext();
      }
    }
    widget.onInteractionChanged(false);
  }

  @override
  void dispose() {
    _pointer = null;
    _drawing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              label: '자유롭게 낙서하는 공간',
              hint: '왼쪽 터치는 이전 소개, 오른쪽 터치는 다음 소개',
              onIncrease: widget.onNext,
              onDecrease: widget.onPrevious,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _startPointer,
                onPointerMove: (event) => _movePointer(event, size),
                onPointerUp: (event) => _finishPointer(event, size),
                onPointerCancel: (event) => _finishPointer(event, size),
                child: RepaintBoundary(
                  child: ClipRect(
                    child: ListenableBuilder(
                      listenable: _drawing,
                      builder: (context, _) => CustomPaint(
                        key: const Key('waiting-doodle-canvas'),
                        painter: AppDrawingPainter(
                          strokes: _drawing.visibleStrokes,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: ListenableBuilder(
                listenable: _drawing,
                builder: (context, _) => IconButton(
                  tooltip: '낙서 되돌리기',
                  onPressed: _drawing.canUndo ? _drawing.undo : null,
                  icon: const Icon(Icons.undo),
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
