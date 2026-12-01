import 'dart:math' as math;
import 'dart:ui';

import '../data/story_card_scene.dart';

class StoryCardCameraFraming {
  const StoryCardCameraFraming({
    required this.previewSize,
    required this.viewportSize,
    required this.frameRect,
  });

  final Size previewSize;
  final Size viewportSize;
  final Rect frameRect;

  Size get frameSize => frameRect.size;

  static Rect guideRectFor({
    required Size viewportSize,
    required double aspectRatio,
  }) {
    if (!aspectRatio.isFinite || aspectRatio <= 0) {
      throw ArgumentError.value(aspectRatio, 'aspectRatio');
    }
    if (viewportSize.isEmpty) {
      return Rect.zero;
    }
    final width = math.min(
      viewportSize.width * 0.86,
      viewportSize.height * 0.58 * aspectRatio,
    );
    return Rect.fromCenter(
      center: viewportSize.center(Offset.zero),
      width: width,
      height: width / aspectRatio,
    );
  }

  Rect get previewRect {
    final scale = _coverScale(previewSize, viewportSize);
    return Rect.fromCenter(
      center: viewportSize.center(Offset.zero),
      width: previewSize.width * scale,
      height: previewSize.height * scale,
    );
  }

  StoryCardBackgroundTransform imageTransformFor(Size imageSize) {
    final imageToPreview = _coverScale(imageSize, previewSize);
    final previewToViewport = _coverScale(previewSize, viewportSize);
    final imageToFrame = _coverScale(imageSize, frameSize);
    final scale = imageToPreview * previewToViewport / imageToFrame;
    if (!frameRect.left.isFinite ||
        !frameRect.top.isFinite ||
        !frameRect.right.isFinite ||
        !frameRect.bottom.isFinite ||
        frameRect.intersect(Offset.zero & viewportSize) != frameRect) {
      throw ArgumentError.value(
        frameRect,
        'frameRect',
        'The frame must be inside the viewport.',
      );
    }
    if (!scale.isFinite ||
        scale < storyCardMinBackgroundScale ||
        scale > storyCardMaxBackgroundScale) {
      throw const FormatException('Unsupported camera framing scale.');
    }
    final centerDelta = viewportSize.center(Offset.zero) - frameRect.center;
    return StoryCardBackgroundTransform(
      scale: scale,
      offsetX: centerDelta.dx / frameSize.width,
      offsetY: centerDelta.dy / frameSize.height,
    );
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
