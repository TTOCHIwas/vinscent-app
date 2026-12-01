import 'dart:math' as math;
import 'dart:ui';

import '../data/story_card_scene.dart';

class StoryCardCameraFraming {
  const StoryCardCameraFraming({
    required this.previewSize,
    required this.frameSize,
  });

  final Size previewSize;
  final Size frameSize;

  Rect get previewRect {
    final scale = _coverScale(previewSize, frameSize);
    return Rect.fromCenter(
      center: frameSize.center(Offset.zero),
      width: previewSize.width * scale,
      height: previewSize.height * scale,
    );
  }

  StoryCardBackgroundTransform imageTransformFor(Size imageSize) {
    final imageToPreview = _coverScale(imageSize, previewSize);
    final previewToFrame = _coverScale(previewSize, frameSize);
    final imageToFrame = _coverScale(imageSize, frameSize);
    final scale = imageToPreview * previewToFrame / imageToFrame;
    if (!scale.isFinite ||
        scale < storyCardMinBackgroundScale ||
        scale > storyCardMaxBackgroundScale) {
      throw const FormatException('Unsupported camera framing scale.');
    }
    return StoryCardBackgroundTransform(scale: scale, offsetX: 0, offsetY: 0);
  }

  static double _coverScale(Size source, Size destination) {
    for (final size in [source, destination]) {
      if (size.isEmpty || !size.width.isFinite || !size.height.isFinite) {
        throw ArgumentError.value(
          size,
          'size',
          'A finite positive size is required.',
        );
      }
    }
    return math.max(
      destination.width / source.width,
      destination.height / source.height,
    );
  }
}
