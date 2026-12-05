import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final material in AppGlassMaterial.values) {
      testWidgets('$brightness $material 재질 변경에도 크기와 버튼 동작을 보존한다', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 180,
                height: 64,
                child: AppGlassSurface(
                  brightness: brightness,
                  material: material,
                  cornerRadius: 28,
                  child: TextButton(
                    onPressed: () => taps++,
                    child: const Text('실행'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byType(AppGlassSurface)),
          const Size(180, 64),
        );
        expect(find.byType(LiquidGlassLayer), findsOneWidget);
        expect(find.byType(LiquidGlass), findsOneWidget);
        await tester.tap(find.text('실행'));
        expect(taps, 1);
        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('$brightness 고대비 표면은 배경을 가리고 GPU 효과를 만들지 않는다', (tester) async {
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(highContrast: true),
            child: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: ColoredBox(
                  color: Colors.blue,
                  child: SizedBox(
                    width: 160,
                    height: 56,
                    child: AppGlassSurface(
                      brightness: brightness,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LiquidGlassLayer), findsNothing);
      expect(find.byType(BackdropFilter), findsNothing);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(boundaryKey),
      );
      final pixels = await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final center =
              ((image.height ~/ 2) * image.width + image.width ~/ 2) * 4;
          return List.generate(4, (i) => data.getUint8(center + i));
        } finally {
          image.dispose();
        }
      });
      expect(
        pixels,
        brightness == Brightness.dark
            ? [32, 32, 36, 255]
            : [255, 255, 255, 255],
      );
    });
  }

  testWidgets('배경만 클립하면 바깥으로 펼친 조작부도 누를 수 있다', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 180,
            height: 100,
            child: AppGlassSurface(
              clipChild: false,
              cornerRadius: 40,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox.square(
                  dimension: 24,
                  child: GestureDetector(
                    key: const ValueKey('corner-control'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps++,
                    child: const ColoredBox(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(
      tester.getTopLeft(find.byKey(const ValueKey('corner-control'))) +
          const Offset(2, 2),
    );
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
