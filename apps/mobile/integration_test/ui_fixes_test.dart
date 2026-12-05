// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/core/drawing/app_drawing.dart';
import 'package:vinscent/core/drawing/app_drawing_controller.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_canvas.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_canvas_layout.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_style_controls.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_toolbar.dart';
import 'package:vinscent/core/presentation/widgets/app_confirmation_dialog.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_hsv_color_picker_sheet.dart';
import 'package:vinscent/core/presentation/widgets/app_page_header.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/calendar/data/calendar_cell_preview_mode.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_cell_preview_filter_sheet.dart';

import 'film_orientation_test.dart' as film;

void main() {
  film.main();
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('태블릿의 공통 그림 패널·표시 설정·색상·확인창이 동작한다', (tester) async {
    final drawing = AppDrawingController();
    addTearDown(drawing.dispose);
    await tester.runAsync(AppGlassSurface.precache);
    late BuildContext pageContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) {
            pageContext = context;
            return Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    AppPageHeader(
                      title: '',
                      onBackPressed: () {},
                      action: const Icon(Icons.check_rounded),
                    ),
                    Expanded(
                      child: ListenableBuilder(
                        listenable: drawing,
                        builder: (_, _) => AppDrawingCanvasLayout(
                          toolbar: AppDrawingToolbar(
                            embedded: true,
                            keyPrefix: 'native-drawing',
                            selectedTool: drawing.selectedTool,
                            isReadOnly: false,
                            canUndo: drawing.canUndo,
                            canClear: drawing.canClear,
                            onToolChanged: drawing.selectTool,
                            onUndoPressed: drawing.undo,
                            onClearPressed: drawing.clear,
                          ),
                          canvas: ColoredBox(
                            color: AppColors.formSurface,
                            child: AppDrawingCanvas(
                              key: const Key('native-drawing-canvas'),
                              strokes: drawing.visibleStrokes,
                              isReadOnly: false,
                              onStrokeStart: drawing.startStroke,
                              onStrokeUpdate: drawing.updateStroke,
                              onStrokeEnd: drawing.endStroke,
                            ),
                          ),
                          controlsBuilder: (extent) => AppDrawingStyleControls(
                            embedded: true,
                            keyPrefix: 'native-drawing',
                            canvasExtent: extent,
                            previewClearance: AppDrawingToolbar.height,
                            selectedColor: drawing.selectedColor,
                            selectedStrokeWidth: drawing.selectedStrokeWidth,
                            showColorSelection:
                                drawing.selectedTool == AppDrawingTool.pen,
                            onColorChanged: drawing.selectColor,
                            onPickColor: null,
                            onStrokeWidthChanged: drawing.selectStrokeWidth,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final canvas = find.byKey(const Key('native-drawing-canvas'));
    final rect = tester.getRect(canvas);
    if (MediaQuery.sizeOf(pageContext).height > 1000) {
      expect(rect.width, greaterThan(512));
    }
    await tester.dragFrom(
      rect.center - const Offset(120, 80),
      const Offset(220, 160),
    );
    await tester.pumpAndSettle();
    expect(drawing.hasVisibleContent, isTrue);
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    await binding.takeScreenshot('tablet-drawing-panel');
    final choice = showCalendarCellPreviewFilterSheet(
      context: pageContext,
      selectedMode: CalendarCellPreviewMode.all,
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('calendar-preview-options');
    await tester.tap(find.text('일정만'));
    await tester.pumpAndSettle();
    expect(await choice, CalendarCellPreviewMode.eventsOnly);
    final confirmation = showAppConfirmationDialog(
      context: pageContext,
      title: '그림을 지울까요?',
      message: '현재 그린 내용을 모두 지워요.',
      confirmLabel: '지우기',
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('shared-confirmation-dialog');
    await tester.tap(find.byKey(const Key('app-confirmation-cancel')));
    await tester.pumpAndSettle();
    expect(await confirmation, isFalse);
    final colorChoice = showAppHsvColorPickerSheet(
      context: pageContext,
      initialColor: Colors.blue,
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('shared-color-picker');
    await tester.tap(find.byKey(const ValueKey('app-hsv-color-picker-cancel')));
    await tester.pumpAndSettle();
    expect(await colorChoice, isNull);
    await tester.tap(find.byKey(const ValueKey('native-drawing-undo')));
    await tester.pumpAndSettle();
    expect(drawing.hasVisibleContent, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
