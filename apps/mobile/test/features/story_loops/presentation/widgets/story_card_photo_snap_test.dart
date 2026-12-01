import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/data/story_card_scene.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_photo_snap.dart';

StoryCardBackgroundTransform _transform({
  double scale = 1,
  double offsetX = 0,
  double offsetY = 0,
  double rotation = 0,
}) => StoryCardBackgroundTransform(
  scale: scale,
  offsetX: offsetX,
  offsetY: offsetY,
  rotation: rotation,
);

void main() {
  late StoryCardPhotoSnapController controller;
  const frame = Size(300, 300);
  const landscape = Size(600, 300);

  setUp(() => controller = StoryCardPhotoSnapController());

  StoryCardPhotoSnapResult resolve(
    StoryCardBackgroundTransform transform, {
    Size image = landscape,
    Size frameSize = frame,
    bool snapScale = true,
  }) => controller.resolve(
    transform: transform,
    imageSize: image,
    frameSize: frameSize,
    snapScale: snapScale,
  );

  test('가로 사진의 폭 맞춤 배율은 cover 배율과 구분한다', () {
    final result = resolve(_transform(scale: 0.51));

    expect(result.transform.scale, closeTo(0.5, 0.000001));
    expect(result.isWidthSnapped, isTrue);
    expect(result.isHeightSnapped, isFalse);
  });

  test('세로 사진의 높이 맞춤 배율을 계산한다', () {
    final result = resolve(
      _transform(scale: 0.51),
      image: const Size(300, 600),
    );

    expect(result.transform.scale, closeTo(0.5, 0.000001));
    expect(result.isHeightSnapped, isTrue);
  });

  test('폭에 붙은 배율은 진입 범위를 넘어도 해제 범위까지 유지한다', () {
    resolve(_transform(scale: 0.51));
    final held = resolve(_transform(scale: 0.52));
    final released = resolve(_transform(scale: 0.53));

    expect(held.transform.scale, 0.5);
    expect(released.transform.scale, 0.53);
    expect(released.isWidthSnapped, isFalse);
  });

  test('프레임 중심에 가까우면 양 축을 독립적으로 정렬한다', () {
    final result = resolve(
      _transform(scale: 1.3, offsetX: 0.02, offsetY: -0.02),
    );

    expect(result.transform.offsetX, 0);
    expect(result.transform.offsetY, 0);
    expect(result.isCenterXSnapped, isTrue);
    expect(result.isCenterYSnapped, isTrue);
  });

  test('중앙 스냅도 해제 임계값을 넘으면 이동을 허용한다', () {
    resolve(_transform(offsetX: 0.02, offsetY: 0.2));
    final held = resolve(_transform(offsetX: 0.04, offsetY: 0.2));
    final released = resolve(_transform(offsetX: 0.06, offsetY: 0.2));

    expect(held.transform.offsetX, 0);
    expect(held.transform.offsetY, 0.2);
    expect(released.transform.offsetX, 0.06);
    expect(released.isCenterXSnapped, isFalse);
  });

  test('회전한 사진의 화면상 폭과 높이로 맞춤 배율을 계산한다', () {
    final result = resolve(_transform(scale: 0.51, rotation: math.pi / 2));

    expect(result.transform.scale, closeTo(0.5, 0.000001));
    expect(result.isWidthSnapped, isFalse);
    expect(result.isHeightSnapped, isTrue);
    expect(result.transform.rotation, math.pi / 2);
  });

  test('대각선 회전에서도 렌더링된 경계 크기를 기준으로 맞춘다', () {
    final scale = 300 / (900 / math.sqrt(2));
    final result = resolve(
      _transform(scale: scale + 0.005, rotation: math.pi / 4),
    );

    expect(result.transform.scale, closeTo(scale, 0.000001));
    expect(result.isWidthSnapped, isTrue);
    expect(result.isHeightSnapped, isTrue);
  });

  test('이동 제스처는 사진 배율을 바꾸지 않는다', () {
    final result = resolve(
      _transform(scale: 0.51, offsetX: 0.02),
      snapScale: false,
    );

    expect(result.transform.scale, 0.51);
    expect(result.isWidthSnapped, isFalse);
    expect(result.transform.offsetX, 0);
  });

  test('맞춤 배율이 허용 범위 밖이면 강제로 붙이지 않는다', () {
    final result = resolve(
      _transform(scale: 0.25),
      image: const Size(10000, 100),
    );

    expect(result.transform.scale, 0.25);
    expect(result.isWidthSnapped, isFalse);
  });

  test('제스처가 끝나면 이전 스냅 잠금을 해제한다', () {
    resolve(_transform(scale: 0.51, offsetX: 0.02));
    controller.end();
    final result = resolve(_transform(scale: 0.52, offsetX: 0.04));

    expect(result.transform.scale, 0.52);
    expect(result.transform.offsetX, 0.04);
  });

  test('화면 크기가 달라도 실제 프레임에 맞는 동일한 배율로 정렬한다', () {
    final result = resolve(
      _transform(scale: 0.505),
      frameSize: const Size(600, 600),
    );

    expect(result.transform.scale, 0.5);
  });

  test('사진과 프레임 비율이 같으면 폭과 높이 스냅을 함께 표시한다', () {
    final result = resolve(_transform(scale: 1.01), image: frame);

    expect(result.transform.scale, 1);
    expect(result.isWidthSnapped, isTrue);
    expect(result.isHeightSnapped, isTrue);
  });

  test('크기 정보가 없을 때는 입력 변형을 보존한다', () {
    final transform = _transform(scale: 1.3, offsetX: 0.01);
    final result = resolve(transform, image: Size.zero);

    expect(result.transform, same(transform));
    expect(result.isCenterXSnapped, isFalse);
  });
}
