import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/application/story_card_camera_framing.dart';

void main() {
  test('미리보기와 촬영 사진 비율이 같으면 카드 기본 배율로 구도를 보존한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(900, 1600),
      frameSize: Size(200, 250),
    );
    final transform = framing.imageTransformFor(const Size(1080, 1920));

    expect(transform.scale, closeTo(1, 0.000001));
    expect(transform.offsetX, 0);
    expect(transform.offsetY, 0);
    expect(framing.previewRect.width, 200);
    expect(framing.previewRect.height, closeTo(200 * 16 / 9, 0.000001));
    expect(framing.previewRect.center, const Offset(100, 125));
  });

  test('미리보기와 촬영 사진 비율이 달라도 미리보기에서 잘린 범위를 재현한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      frameSize: Size(200, 250),
    );
    final transform = framing.imageTransformFor(const Size(300, 400));

    expect(transform.scale, closeTo(4 / 3, 0.000001));
    expect(transform.rotation, 0);
  });

  test('가로 촬영도 프레임 기준의 중앙 채우기를 유지한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(1600, 900),
      frameSize: Size(300, 200),
    );
    final transform = framing.imageTransformFor(const Size(1920, 1080));

    expect(transform.scale, closeTo(1, 0.000001));
    expect(framing.previewRect.center, const Offset(150, 100));
    expect(framing.previewRect.height, 200);
  });

  test('화면 크기가 달라도 동일한 촬영 구도를 저장한다', () {
    const small = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      frameSize: Size(200, 250),
    );
    const large = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      frameSize: Size(400, 500),
    );

    expect(
      small.imageTransformFor(const Size(300, 400)).scale,
      closeTo(large.imageTransformFor(const Size(300, 400)).scale, 0.000001),
    );
  });

  test('유효한 이미지나 프레임 크기가 없으면 변형 계산을 거절한다', () {
    const framing = StoryCardCameraFraming(
      previewSize: Size(90, 160),
      frameSize: Size(200, 250),
    );
    expect(() => framing.imageTransformFor(Size.zero), throwsArgumentError);
    expect(
      () => const StoryCardCameraFraming(
        previewSize: Size.zero,
        frameSize: Size(200, 250),
      ).previewRect,
      throwsArgumentError,
    );
  });
}
