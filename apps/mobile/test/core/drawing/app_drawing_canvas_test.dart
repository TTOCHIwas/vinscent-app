// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/drawing/app_drawing.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_canvas.dart';

void main() {
  for (final expand in [false, true]) {
    testWidgets('normalizes input with expand=$expand', (tester) async {
      AppDrawingPoint? point;
      var ended = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 240,
              height: 360,
              child: AppDrawingCanvas(
                expand: expand,
                strokes: const [],
                isReadOnly: false,
                onStrokeStart: (value) => point = value,
                onStrokeUpdate: (_) {},
                onStrokeEnd: () => ended = true,
              ),
            ),
          ),
        ),
      );

      final paint = find.descendant(
        of: find.byType(AppDrawingCanvas),
        matching: find.byType(CustomPaint),
      );
      final rect = tester.getRect(paint);
      expect(rect.size, expand ? const Size(240, 360) : const Size(240, 240));

      await tester.tapAt(
        rect.topLeft + Offset(rect.width * .75, rect.height * .9),
      );
      expect(point!.x, closeTo(.75, .001));
      expect(point!.y, closeTo(.9, .001));
      expect(ended, isTrue);
    });
  }
}
