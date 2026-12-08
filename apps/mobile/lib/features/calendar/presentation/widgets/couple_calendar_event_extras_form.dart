// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_input_style.dart';

import '../../../../core/drawing/app_drawing.dart';
import '../../../../core/drawing/app_drawing_controller.dart';
import '../../../../core/drawing/widgets/app_drawing_canvas.dart';
import '../../../../core/drawing/widgets/app_canvas_color_picker.dart';
import '../../../../core/drawing/widgets/app_drawing_canvas_layout.dart';
import '../../../../core/drawing/widgets/app_drawing_style_controls.dart';
import '../../../../core/drawing/widgets/app_drawing_toolbar.dart';
import '../../../../core/presentation/widgets/app_page_header.dart';
import '../../../../core/theme/app_colors.dart';
import 'calendar_event_form_style.dart';

enum CalendarEventExtrasMode { drawing, memo }

class CoupleCalendarEventExtrasForm extends StatelessWidget {
  const CoupleCalendarEventExtrasForm({
    super.key,
    required this.memoController,
    required this.drawingController,
    required this.mode,
    required this.canEdit,
    required this.isSaving,
    required this.onModeChanged,
    required this.onClearDrawing,
    this.onBackPressed,
    this.onSavePressed,
    this.showHeader = true,
  });

  static const _memoMaxLength = 500;

  final TextEditingController memoController;
  final AppDrawingController drawingController;
  final CalendarEventExtrasMode mode;
  final bool canEdit;
  final bool isSaving;
  final ValueChanged<CalendarEventExtrasMode> onModeChanged;
  final VoidCallback onClearDrawing;
  final VoidCallback? onBackPressed;
  final VoidCallback? onSavePressed;
  final bool showHeader;

  bool get _isEnabled => canEdit && !isSaving;

  @override
  Widget build(BuildContext context) {
    final isDrawing = mode == CalendarEventExtrasMode.drawing;
    final saveIcon = isSaving
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.brandAction,
            ),
          )
        : const Icon(Icons.check_rounded);
    return Material(
      color: AppColors.background,
      child: Column(
        key: const Key('calendar-event-extras-step'),
        children: [
          if (showHeader)
            AppPageHeader(
              adaptToLandscape: false,
              title: '',
              onBackPressed: onBackPressed,
              action: IconButton(
                key: const Key('calendar-event-save'),
                tooltip: '일정 저장',
                color: AppColors.brandAction,
                onPressed: _isEnabled ? onSavePressed : null,
                icon: saveIcon,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<CalendarEventExtrasMode>(
                segments: const [
                  ButtonSegment(
                    value: CalendarEventExtrasMode.drawing,
                    icon: Icon(Icons.draw_outlined),
                    label: Text('그림', key: Key('calendar-event-mode-drawing')),
                  ),
                  ButtonSegment(
                    value: CalendarEventExtrasMode.memo,
                    icon: Icon(Icons.notes_outlined),
                    label: Text('메모', key: Key('calendar-event-mode-memo')),
                  ),
                ],
                selected: {mode},
                showSelectedIcon: false,
                style: CalendarEventFormStyle.segmentedButton,
                onSelectionChanged: _isEnabled
                    ? (selection) => onModeChanged(selection.single)
                    : null,
              ),
            ),
          ),
          Expanded(
            child: isDrawing
                ? _DrawingEditor(
                    controller: drawingController,
                    isEnabled: _isEnabled,
                    onClearDrawing: onClearDrawing,
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: TextField(
                      key: const Key('calendar-event-memo-field'),
                      controller: memoController,
                      enabled: _isEnabled,
                      expands: true,
                      minLines: null,
                      maxLines: null,
                      maxLength: _memoMaxLength,
                      textAlignVertical: TextAlignVertical.top,
                      style: AppInputStyle.textStyle,
                      decoration: CalendarEventFormStyle.inputDecoration(
                        '함께 기억할 내용을 남겨도 좋아요',
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DrawingEditor extends StatefulWidget {
  const _DrawingEditor({
    required this.controller,
    required this.isEnabled,
    required this.onClearDrawing,
  });

  final AppDrawingController controller;
  final bool isEnabled;
  final VoidCallback onClearDrawing;

  @override
  State<_DrawingEditor> createState() => _DrawingEditorState();
}

class _DrawingEditorState extends State<_DrawingEditor> {
  final _colorSamplingKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final isEnabled = widget.isEnabled;
    return AppDrawingCanvasLayout(
      toolbar: AppDrawingToolbar(
        embedded: true,
        keyPrefix: 'calendar-event-drawing',
        selectedTool: controller.selectedTool,
        isReadOnly: !isEnabled,
        canUndo: controller.canUndo,
        canClear: controller.canClear,
        onToolChanged: controller.selectTool,
        onUndoPressed: controller.undo,
        onClearPressed: widget.onClearDrawing,
      ),
      canvasRegionKey: const Key('calendar-event-drawing-canvas-region'),
      canvas: RepaintBoundary(
        key: _colorSamplingKey,
        child: ColoredBox(
          color: AppColors.formSurface,
          child: AppDrawingCanvas(
            key: const Key('calendar-event-drawing-canvas'),
            strokes: controller.visibleStrokes,
            isReadOnly: !isEnabled,
            onStrokeStart: controller.startStroke,
            onStrokeUpdate: controller.updateStroke,
            onStrokeEnd: controller.endStroke,
          ),
        ),
      ),
      controlsBuilder: (canvasExtent) => AppDrawingStyleControls(
        embedded: true,
        previewClearance: AppDrawingToolbar.height,
        keyPrefix: 'calendar-event-drawing',
        canvasExtent: canvasExtent,
        selectedColor: controller.selectedColor,
        selectedStrokeWidth: controller.selectedStrokeWidth,
        showColorSelection: controller.selectedTool == AppDrawingTool.pen,
        onColorChanged: isEnabled ? controller.selectColor : null,
        onPickColor: isEnabled
            ? () => showAppCanvasColorPicker(
                context: context,
                canvasKey: _colorSamplingKey,
                backgroundColor: AppColors.background,
                keyPrefix: 'calendar-event-drawing',
                canOpen: () => mounted && widget.isEnabled,
              )
            : null,
        onStrokeWidthChanged: isEnabled ? controller.selectStrokeWidth : null,
      ),
    );
  }
}
