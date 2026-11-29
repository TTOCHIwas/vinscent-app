import 'package:flutter/material.dart';

import '../../../../core/drawing/app_drawing_controller.dart';
import '../../../../core/drawing/app_drawing_style.dart';
import '../../../../core/drawing/widgets/app_drawing_canvas.dart';
import '../../../../core/theme/app_colors.dart';

class LoginDrawingPad extends StatefulWidget {
  const LoginDrawingPad({super.key});

  @override
  State<LoginDrawingPad> createState() => _LoginDrawingPadState();
}

class _LoginDrawingPadState extends State<LoginDrawingPad> {
  late final AppDrawingController _drawingController;

  @override
  void initState() {
    super.initState();
    _drawingController = AppDrawingController()
      ..selectColor(AppColors.brandAccent)
      ..selectStrokeWidth(AppDrawingStyle.thinStrokeWidth);
  }

  @override
  void dispose() {
    _drawingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _drawingController,
      builder: (context, _) => Column(
        children: [
          Expanded(
            child: Semantics(
              label: '자유롭게 그림을 그리는 공간',
              child: RepaintBoundary(
                child: ClipRect(
                  child: AppDrawingCanvas(
                    expand: true,
                    strokes: _drawingController.visibleStrokes,
                    isReadOnly: false,
                    onStrokeStart: _drawingController.startStroke,
                    onStrokeUpdate: _drawingController.updateStroke,
                    onStrokeEnd: _drawingController.endStroke,
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: '되돌리기',
              onPressed: _drawingController.canUndo
                  ? _drawingController.undo
                  : null,
              icon: const Icon(Icons.undo),
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
