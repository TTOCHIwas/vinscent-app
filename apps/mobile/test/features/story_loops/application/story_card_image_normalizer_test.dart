import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:vinscent/features/story_loops/application/story_card_face_effect.dart';
import 'package:vinscent/features/story_loops/application/story_card_image_normalizer.dart';

void main() {
  const normalizer = StoryCardImageNormalizer();

  test(
    'normalizes a large image to JPEG within the maximum dimension',
    () async {
      final source = image.Image(width: 2400, height: 1200);

      final result = await normalizer.normalize(
        Uint8List.fromList(image.encodePng(source)),
      );
      final decoded = image.decodeImage(result);

      expect(decoded, isNotNull);
      expect(decoded!.width, 2048);
      expect(decoded.height, 1024);
      expect(result[0], 0xFF);
      expect(result[1], 0xD8);
    },
  );

  test('rejects bytes that are not a supported image', () async {
    expect(
      () => normalizer.normalize(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });

  test('셀카는 방향 보정 후 좌우를 반전해 미리보기 방향으로 저장한다', () async {
    final source = image.Image(width: 80, height: 40);
    image.fillRect(
      source,
      x1: 0,
      y1: 0,
      x2: 39,
      y2: 39,
      color: image.ColorRgb8(240, 20, 20),
    );
    image.fillRect(
      source,
      x1: 40,
      y1: 0,
      x2: 79,
      y2: 39,
      color: image.ColorRgb8(20, 20, 240),
    );

    final result = image.decodeJpg(
      await normalizer.normalize(
        Uint8List.fromList(image.encodePng(source)),
        mirrorHorizontally: true,
      ),
    )!;

    expect(result.getPixel(10, 20).b, greaterThan(200));
    expect(result.getPixel(70, 20).r, greaterThan(200));
  });

  test('갤러리와 후면 사진은 입력 좌우 방향을 유지한다', () async {
    final source = image.Image(width: 80, height: 40);
    image.fillRect(
      source,
      x1: 0,
      y1: 0,
      x2: 39,
      y2: 39,
      color: image.ColorRgb8(240, 20, 20),
    );
    image.fillRect(
      source,
      x1: 40,
      y1: 0,
      x2: 79,
      y2: 39,
      color: image.ColorRgb8(20, 20, 240),
    );
    final result = image.decodeJpg(
      await normalizer.normalize(Uint8List.fromList(image.encodePng(source))),
    )!;

    expect(result.getPixel(10, 20).r, greaterThan(200));
    expect(result.getPixel(70, 20).b, greaterThan(200));
  });

  test('셀카 EXIF 회전을 먼저 적용하고 출력 좌표에서 반전한다', () async {
    final source = image.Image(width: 80, height: 40);
    image.fillRect(
      source,
      x1: 0,
      y1: 0,
      x2: 79,
      y2: 19,
      color: image.ColorRgb8(240, 20, 20),
    );
    image.fillRect(
      source,
      x1: 0,
      y1: 20,
      x2: 79,
      y2: 39,
      color: image.ColorRgb8(20, 20, 240),
    );
    source.exif.imageIfd.orientation = 6;

    final result = image.decodeJpg(
      await normalizer.normalize(
        Uint8List.fromList(image.encodeJpg(source)),
        mirrorHorizontally: true,
      ),
    )!;

    expect((result.width, result.height), (40, 80));
    expect(result.getPixel(5, 40).r, greaterThan(200));
    expect(result.getPixel(35, 40).b, greaterThan(200));
  });

  test('정규화 과정에서 선택한 커플 캐릭터를 한 번에 합성한다', () async {
    final source = image.Image(width: 120, height: 200);
    image.fill(source, color: image.ColorRgb8(255, 255, 255));
    final character = image.Image(width: 20, height: 20, numChannels: 4);
    image.fill(character, color: image.ColorRgba8(230, 30, 40, 255));
    final asset = StoryCardCharacterAsset.fromBytes(
      Uint8List.fromList(image.encodePng(character)),
    );

    final result = await normalizer.normalize(
      Uint8List.fromList(image.encodePng(source)),
      characterComposition: StoryCardCharacterComposition(
        asset: asset,
        face: const StoryCardFaceObservation(
          normalizedBounds: Rect.fromLTWH(0.1, 0.35, 0.2, 0.22),
        ),
      ),
    );
    final decoded = image.decodeImage(result)!;

    final containsCharacterColor = decoded.any(
      (pixel) => pixel.r > 170 && pixel.g < 110 && pixel.b < 110,
    );
    expect(containsCharacterColor, isTrue);
  });

  test('머리 위 공간이 없으면 촬영 결과에 캐릭터를 합성하지 않는다', () async {
    final source = image.Image(width: 120, height: 200);
    image.fill(source, color: image.ColorRgb8(255, 255, 255));
    final character = image.Image(width: 20, height: 20, numChannels: 4);
    image.fill(character, color: image.ColorRgba8(230, 30, 40, 255));
    final asset = StoryCardCharacterAsset.fromBytes(
      Uint8List.fromList(image.encodePng(character)),
    );

    final result = await normalizer.normalize(
      Uint8List.fromList(image.encodePng(source)),
      characterComposition: StoryCardCharacterComposition(
        asset: asset,
        face: const StoryCardFaceObservation(
          normalizedBounds: Rect.fromLTWH(0.4, 0.08, 0.2, 0.22),
        ),
      ),
    );
    final decoded = image.decodeImage(result)!;

    final containsCharacterColor = decoded.any(
      (pixel) => pixel.r > 170 && pixel.g < 110 && pixel.b < 110,
    );
    expect(containsCharacterColor, isFalse);
  });
}
