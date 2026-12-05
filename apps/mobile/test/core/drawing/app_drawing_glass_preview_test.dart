import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/drawing/app_drawing_style.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_style_controls.dart';

void main() {
  testWidgets('brush preview paints above the glass panel while dragging', (
    tester,
  ) async {
    final boundaryKey = GlobalKey();
    var width = AppDrawingStyle.normalStrokeWidth;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: boundaryKey,
            child: ColoredBox(
              color: Colors.black,
              child: SizedBox.expand(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 40),
                    child: SizedBox(
                      width: 320,
                      child: StatefulBuilder(
                        builder: (context, setState) => AppDrawingStyleControls(
                          canvasExtent: 320,
                          selectedColor: Colors.red,
                          selectedStrokeWidth: width,
                          showColorSelection: true,
                          onColorChanged: (_) {},
                          onPickColor: null,
                          onStrokeWidthChanged: (value) =>
                              setState(() => width = value),
                          keyPrefix: 'glass-preview',
                          previewClearance: 56,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(Slider)),
    );
    await tester.pump();
    final preview = find.byKey(const ValueKey('drawing-width-preview'));
    expect(
      tester.getRect(preview).bottom,
      lessThan(tester.getRect(find.byType(AppDrawingStyleControls)).top),
    );
    final center =
        tester.getCenter(preview) - tester.getTopLeft(find.byKey(boundaryKey));
    await tester.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage();
      try {
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        final offset =
            (center.dy.floor() * image.width + center.dx.floor()) * 4;
        expect(
          bytes!.buffer
              .asUint8List(bytes.offsetInBytes, bytes.lengthInBytes)
              .sublist(offset, offset + 4),
          [255, 255, 255, 255],
        );
      } finally {
        image.dispose();
      }
    });
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('drawing-width-preview')), findsNothing);
  });
}
