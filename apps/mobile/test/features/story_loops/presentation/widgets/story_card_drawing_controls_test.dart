import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/drawing/app_drawing_style.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/features/story_loops/data/story_card_scene.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_drawing_controls.dart';

void main() {
  for (final width in [320.0, 390.0, 800.0]) {
    testWidgets('폭 $width 그리기는 동일 여백의 한 패널로 표시한다', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_subject());
      expect(find.byType(AppGlassSurface), findsOneWidget);
      final panel = tester.getRect(
        find.byKey(const ValueKey('story-card-drawing-panel')),
      );
      expect(panel.left, 12);
      expect(width - panel.right, 12);
      expect(800 - panel.bottom, 12);
      final colors = tester.getRect(
        find.byKey(const ValueKey('story-card-drawing-color-palette')),
      );
      expect(colors.bottom, lessThanOrEqualTo(800 - 34));
      expect(
        find.byKey(const ValueKey('story-card-drawing-pen')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('story-card-drawing-eraser')),
        findsOneWidget,
      );
    });
  }

  testWidgets('통합 패널 위의 브러시 미리보기가 잘리지 않는다', (tester) async {
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(_subject(boundaryKey: boundaryKey));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(Slider)),
    );
    await tester.pump();
    final preview = find.byKey(const ValueKey('drawing-width-preview'));
    final panel = find.byKey(const ValueKey('story-card-drawing-panel'));
    expect(tester.getRect(preview).bottom, lessThan(tester.getRect(panel).top));
    final center = tester.getCenter(preview);
    await tester.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final pixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final offset = (center.dy.floor() * image.width + center.dx.floor()) * 4;
      expect(pixels!.buffer.asUint8List().sublist(offset, offset + 4), [
        255,
        255,
        255,
        255,
      ]);
      image.dispose();
    });
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
  });
}

Widget _subject({Key? boundaryKey}) => MaterialApp(
  home: MediaQuery(
    data: const MediaQueryData(
      padding: EdgeInsets.only(top: 24, bottom: 34),
      viewPadding: EdgeInsets.only(top: 24, bottom: 34),
    ),
    child: Scaffold(
      body: RepaintBoundary(
        key: boundaryKey,
        child: ColoredBox(
          color: Colors.black,
          child: StoryCardDrawingControls(
            selectedTool: StoryCardDrawingTool.pen,
            selectedColor: Colors.black,
            selectedStrokeWidth: AppDrawingStyle.normalStrokeWidth,
            cardAspectRatio: 4 / 5,
            canUndo: true,
            onToolChanged: (_) {},
            onColorChanged: (_) {},
            onStrokeWidthChanged: (_) {},
            onUndoPressed: () {},
            onEyedropperPressed: null,
            onDonePressed: () {},
          ),
        ),
      ),
    ),
  ),
);
