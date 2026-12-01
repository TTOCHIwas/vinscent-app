import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/application/story_card_camera_framing.dart';
import 'package:vinscent/features/story_loops/application/story_card_film_shader.dart';

void main() {
  test('기존 전체 화면 미리보기를 유지하고 가이드 안의 영역만 카드로 옮긴다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(900, 1600),
      viewportSize: Size(400, 800),
      frameRect: Rect.fromLTWH(28, 185, 344, 430),
    );
    final transform = framing.imageTransformFor(const Size(1080, 1920));

    expect(transform.scale, closeTo(450 / 344, 0.000001));
    expect(transform.offsetX, 0);
    expect(transform.offsetY, 0);
    expect(framing.previewRect, const Rect.fromLTWH(-25, 0, 450, 800));
    expect(framing.frameSize, const Size(344, 430));
  });

  test('미리보기와 촬영 사진 비율이 달라도 미리보기에서 잘린 범위를 재현한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      viewportSize: Size(400, 800),
      frameRect: Rect.fromLTWH(28, 185, 344, 430),
    );
    final transform = framing.imageTransformFor(const Size(300, 400));

    expect(transform.scale, closeTo(600 / 344, 0.000001));
    expect(transform.rotation, 0);
    final mapping = StoryCardFilmImageMapping.cover(
      imageSize: const Size(300, 400),
      destination: const Rect.fromLTWH(0, 0, 800, 1000),
      transform: transform,
    );
    expect(mapping.uvOffset.dx, closeTo(128 / 600, 0.000001));
    expect(mapping.uvOffset.dy, closeTo(185 / 800, 0.000001));
    expect(mapping.uvScale.dx, closeTo(344 / 600, 0.000001));
    expect(mapping.uvScale.dy, closeTo(430 / 800, 0.000001));
  });

  test('가로 촬영도 전체 화면 미리보기와 가이드의 잘린 범위를 보존한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(1600, 900),
      viewportSize: Size(800, 400),
      frameRect: Rect.fromLTWH(226, 84, 348, 232),
    );
    final transform = framing.imageTransformFor(const Size(1920, 1080));

    expect(transform.scale, closeTo(450 / 232, 0.000001));
    expect(framing.previewRect, const Rect.fromLTWH(0, -25, 800, 450));
  });

  test('화면 크기가 달라도 동일한 촬영 구도를 저장한다', () {
    const small = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      viewportSize: Size(400, 800),
      frameRect: Rect.fromLTWH(28, 185, 344, 430),
    );
    const large = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      viewportSize: Size(800, 1600),
      frameRect: Rect.fromLTWH(56, 370, 688, 860),
    );

    expect(
      small.imageTransformFor(const Size(300, 400)).scale,
      closeTo(large.imageTransformFor(const Size(300, 400)).scale, 0.000001),
    );
  });

  test('유효한 이미지나 프레임 크기가 없으면 변형 계산을 거절한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      viewportSize: Size(400, 800),
      frameRect: Rect.fromLTWH(28, 185, 344, 430),
    );
    expect(() => framing.imageTransformFor(Size.zero), throwsArgumentError);
    expect(
      () => const StoryCardCameraFraming(
        previewSize: Size.zero,
        viewportSize: Size(400, 800),
        frameRect: Rect.fromLTWH(28, 185, 344, 430),
      ).previewRect,
      throwsArgumentError,
    );
  });

  test('프레임이 화면 중앙에서 벗어나도 같은 사진 지점을 유지한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      viewportSize: Size(400, 800),
      frameRect: Rect.fromLTWH(40, 100, 200, 250),
    );
    final transform = framing.imageTransformFor(const Size(300, 400));
    expect(transform.offsetX, closeTo(0.3, 0.000001));
    expect(transform.offsetY, closeTo(0.7, 0.000001));
  });
}
