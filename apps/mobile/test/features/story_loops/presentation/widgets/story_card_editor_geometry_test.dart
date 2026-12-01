import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_editor_geometry.dart';

void main() {
  for (final type in StoryCardType.values) {
    for (final version in [
      storyCardLegacyLayoutVersion,
      storyCardCurrentLayoutVersion,
    ]) {
      test('${type.name} v$version 촬영 사진 칸은 편집 카드의 같은 사진 칸과 일치한다', () {
        const screenSize = Size(400, 900);
        const padding = EdgeInsets.fromLTRB(10, 30, 10, 20);
        final geometry = StoryCardEditorGeometry.fromScreen(
          screenSize: screenSize,
          safeAreaInsets: padding,
          cardType: type,
          layoutVersion: version,
        );
        expect(geometry.canvasRect.top, greaterThanOrEqualTo(30 + 68));
        expect(geometry.canvasRect.bottom, lessThanOrEqualTo(900 - 20 - 72));
        expect(
          geometry.canvasRect.width / geometry.canvasRect.height,
          closeTo(type.canvasAspectRatioFor(version), 0.000001),
        );

        final layout = StoryCardLayout.fromSize(
          type: type,
          size: geometry.canvasRect.size,
          layoutVersion: version,
        );
        expect(geometry.photoRects, hasLength(type.requiredPhotoCount));
        for (var index = 0; index < type.requiredPhotoCount; index++) {
          expect(
            geometry.photoRects[index],
            layout.photoRects[index].shift(geometry.canvasRect.topLeft),
          );
        }
      });
    }
  }

  test('카드 영역을 확보할 수 없으면 빈 영역을 반환한다', () {
    final geometry = StoryCardEditorGeometry.fromScreen(
      screenSize: const Size(100, 100),
      safeAreaInsets: const EdgeInsets.all(20),
      cardType: StoryCardType.fullBleed,
    );
    expect(geometry.canvasRect.isEmpty, isTrue);
  });
}
