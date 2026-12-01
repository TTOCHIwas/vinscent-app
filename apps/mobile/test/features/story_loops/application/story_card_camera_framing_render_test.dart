import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:vinscent/features/story_loops/application/story_card_camera_framing.dart';
import 'package:vinscent/features/story_loops/application/story_card_canvas_renderer.dart';
import 'package:vinscent/features/story_loops/data/story_card_scene.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';

void main() {
  for (final type in StoryCardType.values) {
    for (final version in [
      storyCardLegacyLayoutVersion,
      storyCardCurrentLayoutVersion,
    ]) {
      testWidgets(
        '${type.name} v$version 저장 사진은 촬영 미리보기에서 잘린 양쪽 표식을 포함하지 않는다',
        (tester) async {
          final source = image.Image(width: 300, height: 400);
          image.fill(source, color: image.ColorRgb8(10, 40, 210));
          image.fillRect(
            source,
            x1: 0,
            y1: 0,
            x2: 59,
            y2: 399,
            color: image.ColorRgb8(240, 10, 10),
          );
          image.fillRect(
            source,
            x1: 240,
            y1: 0,
            x2: 299,
            y2: 399,
            color: image.ColorRgb8(240, 10, 10),
          );
          image.fillRect(
            source,
            x1: 135,
            y1: 180,
            x2: 165,
            y2: 220,
            color: image.ColorRgb8(20, 210, 30),
          );
          final outputSize = type.previewSizeFor(version);
          final layout = StoryCardLayout.fromSize(
            type: type,
            size: outputSize,
            layoutVersion: version,
          );
          final photoRect = layout.photoRects.first;
          const viewportSize = ui.Size(400, 800);
          final ratio = photoRect.width / photoRect.height;
          final guideWidth = math.min(
            viewportSize.width * 0.86,
            viewportSize.height * 0.58 * ratio,
          );
          final guide = ui.Rect.fromCenter(
            center: viewportSize.center(ui.Offset.zero),
            width: guideWidth,
            height: guideWidth / ratio,
          );
          final transform = StoryCardCameraFraming(
            previewSize: const ui.Size(90, 160),
            viewportSize: viewportSize,
            frameRect: guide,
          ).imageTransformFor(const ui.Size(300, 400));
          final scene = StoryCardScene.empty(
            cardType: type,
            layoutVersion: version,
          ).withPhotoTransform(0, transform);

          final rendered = await tester.runAsync(() async {
            final codec = await ui.instantiateImageCodec(
              Uint8List.fromList(image.encodePng(source)),
            );
            final frame = await codec.getNextFrame();
            final recorder = ui.PictureRecorder();
            StoryCardCanvasRenderer.paint(
              canvas: ui.Canvas(recorder),
              size: outputSize,
              scene: scene,
              backgroundImage: frame.image,
            );
            final picture = recorder.endRecording();
            final output = await picture.toImage(
              outputSize.width.toInt(),
              outputSize.height.toInt(),
            );
            try {
              final bytes = await output.toByteData(
                format: ui.ImageByteFormat.png,
              );
              return image.decodePng(bytes!.buffer.asUint8List())!;
            } finally {
              output.dispose();
              picture.dispose();
              frame.image.dispose();
              codec.dispose();
            }
          });

          expect(rendered, isNotNull);
          final left = rendered!.getPixel(
            photoRect.left.ceil() + 2,
            photoRect.center.dy.floor(),
          );
          final right = rendered.getPixel(
            photoRect.right.floor() - 3,
            photoRect.center.dy.floor(),
          );
          final center = rendered.getPixel(
            photoRect.center.dx.floor(),
            photoRect.center.dy.floor(),
          );
          expect(left.b, greaterThan(180));
          expect(left.r, lessThan(50));
          expect(right.b, greaterThan(180));
          expect(right.r, lessThan(50));
          expect(center.g, greaterThan(180));
        },
      );
    }
  }
}
