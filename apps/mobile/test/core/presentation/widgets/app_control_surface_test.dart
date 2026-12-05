import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_control_surface.dart';

void main() {
  for (final highContrast in [false, true]) {
    testWidgets('고대비 $highContrast 환경에서 바탕의 배경 투과를 렌더링으로 확인한다', (tester) async {
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(highContrast: highContrast),
            child: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: const SizedBox(
                  width: 200,
                  height: 80,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ColoredBox(
                              color: Color(0xFFFF0000),
                              child: SizedBox.expand(),
                            ),
                          ),
                          Expanded(
                            child: ColoredBox(
                              color: Color(0xFF0000FF),
                              child: SizedBox.expand(),
                            ),
                          ),
                        ],
                      ),
                      AppControlSurface(child: SizedBox.expand()),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundaryKey),
      );
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          List<int> sample(int x) {
            final offset = (40 * image.width + x) * 4;
            return List.generate(
              4,
              (channel) => pixels.getUint8(offset + channel),
            );
          }

          if (highContrast) {
            expect(sample(50), [25, 25, 25, 255]);
            expect(sample(150), [25, 25, 25, 255]);
          } else {
            final red = sample(50);
            final blue = sample(150);
            for (var channel = 0; channel < 3; channel++) {
              expect(red[channel], closeTo([117, 15, 15][channel], 1));
              expect(blue[channel], closeTo([15, 15, 117][channel], 1));
            }
            expect(red[3], 255);
            expect(blue[3], 255);
          }
        } finally {
          image.dispose();
        }
      });
    });
  }
}
