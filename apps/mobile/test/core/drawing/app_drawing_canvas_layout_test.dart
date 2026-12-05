// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/drawing/app_drawing.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_canvas_layout.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_toolbar.dart';

void main() {
  for (final size in [
    const Size(393, 844),
    const Size(1200, 1600),
    const Size(1600, 900),
  ]) {
    testWidgets('$size 그림 영역은 고정 상한 없이 화면 너비를 사용한다', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(home: _layout()));
      final canvas = tester.getRect(find.byKey(const Key('drawing-area')));
      final tools = tester.getRect(
        find.byKey(const ValueKey('layout-toolbar')),
      );
      if (size.width < size.height) {
        expect(canvas.width, closeTo(size.width - 32, .01));
      } else {
        expect(canvas.bottom + 16, closeTo(tools.top, .01));
      }
      expect(canvas.height, canvas.width);
      expect(
        canvas.bottom,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('layout-toolbar'))).dy,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

Widget _layout() => AppDrawingCanvasLayout(
  canvas: const SizedBox.expand(key: Key('drawing-area')),
  toolbar: AppDrawingToolbar(
    embedded: true,
    keyPrefix: 'layout',
    selectedTool: AppDrawingTool.pen,
    isReadOnly: false,
    canUndo: false,
    onToolChanged: (_) {},
    onUndoPressed: () {},
  ),
  controlsBuilder: (_) => const SizedBox(height: 120),
);
