import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/features/story_loops/application/story_card_canvas_renderer.dart';
import 'package:vinscent/features/story_loops/application/story_card_film_shader.dart';
import 'package:vinscent/features/story_loops/data/story_card_film_look.dart';
import 'package:vinscent/features/story_loops/data/story_card_scene.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_film_filtered_preview.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('필터는 카드와 입력 종류별 미리보기의 사진 방향을 보존한다', (tester) async {
    final sourceRecorder = ui.PictureRecorder();
    final sourceCanvas = Canvas(sourceRecorder);
    for (final (rect, color) in [
      (const Rect.fromLTWH(0, 0, 50, 62.5), Colors.red),
      (const Rect.fromLTWH(50, 0, 50, 62.5), Colors.green),
      (const Rect.fromLTWH(0, 62.5, 50, 62.5), Colors.blue),
      (const Rect.fromLTWH(50, 62.5, 50, 62.5), Colors.yellow),
    ]) {
      sourceCanvas.drawRect(rect, Paint()..color = color);
    }
    final sourcePicture = sourceRecorder.endRecording();
    final source = await tester.runAsync(() => sourcePicture.toImage(100, 125));
    sourcePicture.dispose();
    addTearDown(source!.dispose);
    final program = await tester.runAsync(StoryCardFilmShaderProgram.load);

    for (final type in StoryCardType.values) {
      final size = type.previewSize / 8;
      final scene = StoryCardScene.empty(cardType: type);
      final original = await tester.runAsync(
        () => _render(scene, size, source, program!),
      );
      for (final look in StoryCardFilmLook.values) {
        final film = StoryCardFilmState(look: look, seed: 42);
        final filtered = await tester.runAsync(
          () => _render(
            scene.copyWith(
              film: film,
              additionalPhotoFilms: List.filled(
                type.requiredPhotoCount - 1,
                film,
              ),
            ),
            size,
            source,
            program!,
          ),
        );
        _expectDirection(original!, filtered!, size, '${type.name}/${look.id}');
      }
    }

    expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
    final boundaryKey = GlobalKey();
    for (final engineInput in [false, true]) {
      if (engineInput) {
        await IntegrationTestWidgetsFlutterBinding.instance
            .convertFlutterSurfaceToImage();
      }
      for (final look in StoryCardFilmLook.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: SizedBox(
                  width: 100,
                  height: 125,
                  child: StoryCardFilmFilteredPreview(
                    film: StoryCardFilmState(look: look, seed: 42),
                    image: engineInput ? null : source,
                    child: engineInput
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              RawImage(image: source, fit: BoxFit.fill),
                              const Positioned(
                                left: 0,
                                top: 0,
                                width: 1,
                                height: 1,
                                child: ColoredBox(color: Colors.black),
                              ),
                            ],
                          )
                        : RawImage(image: source, fit: BoxFit.fill),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.runAsync(StoryCardFilmShaderProgram.load);
        await tester.pumpAndSettle();
        if (engineInput) {
          final rect = tester.getRect(find.byKey(boundaryKey));
          final screenshot = await IntegrationTestWidgetsFlutterBinding.instance
              .takeScreenshot('engine-${look.id}');
          await tester.runAsync(() async {
            final codec = await ui.instantiateImageCodec(
              Uint8List.fromList(screenshot),
            );
            final image = (await codec.getNextFrame()).image;
            final pixels = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final scale =
                image.width /
                (tester.view.physicalSize.width / tester.view.devicePixelRatio);
            final crop = ByteData(100 * 125 * 4);
            for (var y = 0; y < 125; y++) {
              for (var x = 0; x < 100; x++) {
                final from =
                    (((rect.top + y) * scale).floor() * image.width +
                        ((rect.left + x) * scale).floor()) *
                    4;
                crop.setUint32((y * 100 + x) * 4, pixels.getUint32(from));
              }
            }
            _expectDirection(
              (await source.toByteData(format: ui.ImageByteFormat.rawRgba))!,
              crop,
              const Size(100, 125),
              'engine-screen/${look.id}',
            );
            image.dispose();
            codec.dispose();
          });
          continue;
        }
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final pixels = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          final original = await source.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          _expectDirection(
            original!,
            pixels!,
            const Size(100, 125),
            '${engineInput ? 'composited-input' : 'photo-adjustment'}/${look.id}',
          );
          image.dispose();
        });
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}

Future<ByteData> _render(
  StoryCardScene scene,
  Size size,
  ui.Image source,
  ui.FragmentProgram program,
) async {
  final recorder = ui.PictureRecorder();
  StoryCardCanvasRenderer.paint(
    canvas: Canvas(recorder),
    size: size,
    scene: scene,
    backgroundImages: List.filled(scene.cardType.requiredPhotoCount, source),
    filmProgram: program,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  picture.dispose();
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  } finally {
    image.dispose();
  }
}

void _expectDirection(
  ByteData original,
  ByteData filtered,
  Size size,
  String name,
) {
  final width = size.width.toInt();
  final height = size.height.toInt();
  var matched = 0;
  var sampled = 0;
  for (var y = 4; y < height - 4; y += 7) {
    for (var x = 4; x < width - 4; x += 7) {
      final offset = (y * width + x) * 4;
      final expected = _colorRegion(original, offset);
      if (expected == 0) continue;
      sampled++;
      if (_colorRegion(filtered, offset) == expected) matched++;
    }
  }
  expect(sampled, greaterThan(20), reason: name);
  final probes = [
    for (final point in [const Offset(.25, .25), const Offset(.25, .75)])
      filtered.buffer
          .asUint8List(
            filtered.offsetInBytes +
                ((point.dy * height).floor() * width +
                        (point.dx * width).floor()) *
                    4,
            4,
          )
          .toList(),
  ];
  expect(matched / sampled, greaterThan(.9), reason: '$name 사진 방향 $probes');
}

int _colorRegion(ByteData pixels, int offset) {
  final r = pixels.getUint8(offset);
  final g = pixels.getUint8(offset + 1);
  final b = pixels.getUint8(offset + 2);
  if (r > 180 && g > 180 && b > 180) return 0;
  if (r > b + 60 && g > b + 60) return 4;
  if (r > g + 40 && r > b + 40) return 1;
  if (g > r + 40 && g > b + 40) return 2;
  if (b > r + 40 && b > g + 40) return 3;
  return 0;
}
