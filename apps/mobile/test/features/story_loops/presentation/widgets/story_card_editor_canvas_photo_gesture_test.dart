import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/application/story_card_editor_session.dart';
import 'package:vinscent/features/story_loops/data/story_card_scene.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_editor_canvas.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_interactive_viewport.dart';

void main() {
  testWidgets('그림 모드의 한 손가락 입력은 확대 상태에서도 펜에만 전달한다', (tester) async {
    var viewportBeginCount = 0;
    var viewportUpdateCount = 0;
    var strokeStartCount = 0;
    var strokeUpdateCount = 0;
    var strokeEndCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 400,
              child: StoryCardEditorCanvas(
                backgroundImages: const [],
                scene: StoryCardScene.empty(cardType: StoryCardType.fullBleed),
                visibleStrokes: const [],
                interactionMode: StoryCardEditorTool.drawing,
                onStrokeStart: (_, _) => strokeStartCount += 1,
                onStrokeUpdate: (_, _) => strokeUpdateCount += 1,
                onStrokeEnd: (_) => strokeEndCount += 1,
                onStrokeCancel: (_) {},
                onPhotoTapped: (_) {},
                onPhotosReordered: (_, _) {},
                onCardTypeStep: (_) {},
                onTextLayerScaleStart: (_, _) {},
                onTextLayerScaleUpdate: (_, _, _) {},
                onTextLayerScaleEnd: () {},
                viewportGestures: StoryCardViewportGestures(
                  isZoomed: () => true,
                  begin: (_) => viewportBeginCount += 1,
                  update: (_, _) => viewportUpdateCount += 1,
                  end: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.byType(StoryCardEditorCanvas), const Offset(80, 40));
    await tester.pump();

    expect(strokeStartCount, 1);
    expect(strokeUpdateCount, greaterThan(0));
    expect(strokeEndCount, 1);
    expect(viewportBeginCount, 0);
    expect(viewportUpdateCount, 0);
  });

  testWidgets('사진 칸 탭, 카드 유형 스와이프, 네컷 길게 눌러 이동을 구분한다', (tester) async {
    final image = await _solidImage();
    addTearDown(image.dispose);
    int? tappedIndex;
    int? typeStep;
    (int, int)? reordered;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 400,
              child: StoryCardEditorCanvas(
                backgroundImages: [image, null, image, image],
                scene: StoryCardScene.empty(
                  cardType: StoryCardType.fourCutGrid,
                ),
                visibleStrokes: const [],
                interactionMode: StoryCardEditorTool.background,
                onStrokeStart: (_, _) {},
                onStrokeUpdate: (_, _) {},
                onStrokeEnd: (_) {},
                onStrokeCancel: (_) {},
                onPhotoTapped: (index) => tappedIndex = index,
                onPhotosReordered: (from, to) => reordered = (from, to),
                onCardTypeStep: (step) => typeStep = step,
                onTextLayerScaleStart: (_, _) {},
                onTextLayerScaleUpdate: (_, _, _) {},
                onTextLayerScaleEnd: () {},
                viewportGestures: StoryCardViewportGestures(
                  isZoomed: () => false,
                  begin: (_) {},
                  update: (_, _) {},
                  end: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final canvas = find.byType(StoryCardEditorCanvas);
    final rect = tester.getRect(canvas);
    await tester.tapAt(rect.topLeft + const Offset(70, 80));
    expect(tappedIndex, 0);

    await tester.tapAt(rect.topLeft + const Offset(245, 80));
    expect(tappedIndex, 1);

    await tester.drag(canvas, const Offset(-120, 0));
    await tester.pump();
    expect(typeStep, 1);

    final gesture = await tester.startGesture(
      rect.topLeft + const Offset(70, 80),
    );
    await tester.pump(const Duration(milliseconds: 520));
    await gesture.moveTo(rect.topLeft + const Offset(245, 80));
    await gesture.up();
    await tester.pump();
    expect(reordered, (0, 1));
  });
}

Future<ui.Image> _solidImage() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 20, 20),
    Paint()..color = Colors.red,
  );
  return recorder.endRecording().toImage(20, 20);
}
