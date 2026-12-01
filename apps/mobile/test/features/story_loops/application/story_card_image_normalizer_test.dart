import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:vinscent/features/story_loops/application/story_card_face_effect.dart';
import 'package:vinscent/features/story_loops/application/story_card_image_normalizer.dart';

void main() {
  const normalizer = StoryCardImageNormalizer();

  test('큰 사진은 긴 변 2048로 제한해 저장 크기를 조절한다', () async {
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
  });

  test('1080p JPEG는 방향과 합성 보정이 없으면 재압축하지 않는다', () async {
    final source = image.encodeJpg(
      image.Image(width: 1920, height: 1080),
      quality: 97,
    );

    final result = await normalizer.normalize(source);

    expect(result, orderedEquals(source));
    final decoded = image.decodeJpg(result)!;
    expect((decoded.width, decoded.height), (1920, 1080));
  });

  test('1080p 사진의 EXIF 방향을 보정해도 해상도는 보존한다', () async {
    final source = image.Image(width: 1920, height: 1080);
    source.exif.imageIfd.orientation = 6;

    final result = image.decodeJpg(
      await normalizer.normalize(image.encodeJpg(source)),
    )!;

    expect((result.width, result.height), (1080, 1920));
    expect(result.exif.imageIfd.hasOrientation, isFalse);
  });

  test('2048보다 큰 사진은 가는 선을 누락하지 않고 평균 보간해 축소한다', () async {
    final source = image.Image(width: 4096, height: 32);
    for (final pixel in source) {
      final gray = pixel.x.isEven ? 0 : 255;
      pixel.setRgb(gray, gray, gray);
    }

    final result = image.decodeJpg(
      await normalizer.normalize(image.encodePng(source)),
    )!;

    expect((result.width, result.height), (2048, 16));
    expect(result.getPixel(1024, 8).r, closeTo(127, 2));
  });

  test('새 JPEG는 품질 95보다 작게 저장하면서 미세 명암 손실을 제한한다', () async {
    final random = math.Random(42);
    final source = image.Image(width: 256, height: 256);
    for (final pixel in source) {
      final gray = random.nextInt(256);
      pixel.setRgb(gray, gray, gray);
    }

    final encoded = await normalizer.normalize(image.encodePng(source));
    final result = image.decodeJpg(encoded)!;
    var error = 0.0;
    for (final pixel in source) {
      error += (pixel.r - result.getPixel(pixel.x, pixel.y).r).abs();
    }

    expect(
      encoded.length,
      lessThan(image.encodeJpg(source, quality: 95).length * 0.9),
    );
    expect(error / (source.width * source.height), lessThan(3.5));
  });

  test('용량 초과 사진은 픽셀 크기를 줄이기 전에 압축률을 조절한다', () async {
    final source = _noiseImage(2048, 1536);
    final bytes = image.encodeJpg(source, quality: 95);
    expect(bytes.length, greaterThan(5 * 1024 * 1024));

    final result = await normalizer.normalize(bytes);
    final decoded = image.decodeJpg(result)!;

    expect(result.length, lessThanOrEqualTo(5 * 1024 * 1024));
    expect((decoded.width, decoded.height), (2048, 1536));
  });

  test('압축률 조절로도 용량을 넘으면 비율을 유지하며 5MB 안으로 축소한다', () async {
    final source = _noiseImage(2048, 2048);
    final result = await normalizer.normalize(image.encodePng(source));
    final decoded = image.decodeJpg(result)!;

    expect(result.length, lessThanOrEqualTo(5 * 1024 * 1024));
    expect(decoded.width, lessThan(source.width));
    expect(decoded.width / decoded.height, 1);
  });

  test('사진 정규화 중에도 UI 이벤트 루프를 처리한다', () async {
    var handledEvent = false;
    final source = image.encodePng(image.Image(width: 256, height: 256));
    final pending = normalizer.normalize(source);
    Timer.run(() => handledEvent = true);

    await pending;

    expect(handledEvent, isTrue);
  });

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

image.Image _noiseImage(int width, int height) {
  final random = math.Random(43);
  final bytes = Uint8List(width * height * 3);
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = random.nextInt(256);
  }
  return image.Image.fromBytes(
    width: width,
    height: height,
    bytes: bytes.buffer,
    numChannels: 3,
  );
}
