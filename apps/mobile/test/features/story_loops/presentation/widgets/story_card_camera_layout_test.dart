import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_layout.dart';

void main() {
  for (final size in [
    const Size(411, 891),
    const Size(891, 411),
    const Size(1240, 790),
  ]) {
    test('촬영 프레임은 안전 영역에 8dp 여백을 두고 비율·중앙을 유지한다: $size', () {
      const insets = EdgeInsets.fromLTRB(12, 30, 20, 24);
      final available = Rect.fromLTRB(
        insets.left,
        insets.top,
        size.width - insets.right,
        size.height - insets.bottom,
      ).deflate(8);
      for (final aspect in [.8, 1.0, 1.5]) {
        final frame = StoryCardCameraLayout.previewRect(
          viewport: size,
          safeInsets: insets,
          aspectRatio: aspect,
        );
        expect(frame.center, available.center);
        expect(frame.width / frame.height, closeTo(aspect, .000001));
        expect(
          frame.width <= available.width && frame.height <= available.height,
          isTrue,
        );
        expect(
          (frame.width - available.width).abs() < .000001 ||
              (frame.height - available.height).abs() < .000001,
          isTrue,
        );
      }
    });
  }
}
