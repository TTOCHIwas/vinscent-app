import 'dart:math' as math;
import 'dart:ui';

import '../../data/story_card_scene.dart';

class StoryCardPhotoSnapResult {
  const StoryCardPhotoSnapResult({
    required this.transform,
    this.isWidthSnapped = false,
    this.isHeightSnapped = false,
    this.isCenterXSnapped = false,
    this.isCenterYSnapped = false,
  });

  final StoryCardBackgroundTransform transform;
  final bool isWidthSnapped;
  final bool isHeightSnapped;
  final bool isCenterXSnapped;
  final bool isCenterYSnapped;
}

enum _SizeSnapAxis { width, height }

class StoryCardPhotoSnapController {
  StoryCardPhotoSnapController({
    this.enterThreshold = 8,
    this.releaseThreshold = 14,
  }) : assert(enterThreshold >= 0),
       assert(releaseThreshold >= enterThreshold);

  final double enterThreshold;
  final double releaseThreshold;
  _SizeSnapAxis? _lockedSizeAxis;
  bool _isCenterXLocked = false;
  bool _isCenterYLocked = false;

  StoryCardPhotoSnapResult resolve({
    required StoryCardBackgroundTransform transform,
    required Size imageSize,
    required Size frameSize,
    bool snapScale = true,
  }) {
    if (imageSize.isEmpty ||
        frameSize.isEmpty ||
        !imageSize.width.isFinite ||
        !imageSize.height.isFinite ||
        !frameSize.width.isFinite ||
        !frameSize.height.isFinite) {
      end();
      return StoryCardPhotoSnapResult(transform: transform);
    }

    final cover = math.max(
      frameSize.width / imageSize.width,
      frameSize.height / imageSize.height,
    );
    final cosine = math.cos(transform.rotation).abs();
    final sine = math.sin(transform.rotation).abs();
    final width = cover * (imageSize.width * cosine + imageSize.height * sine);
    final height = cover * (imageSize.width * sine + imageSize.height * cosine);
    final targets =
        [
              (
                axis: _SizeSnapAxis.width,
                scale: frameSize.width / width,
                extent: width,
              ),
              (
                axis: _SizeSnapAxis.height,
                scale: frameSize.height / height,
                extent: height,
              ),
            ]
            .where(
              (target) =>
                  target.scale >= storyCardMinBackgroundScale &&
                  target.scale <= storyCardMaxBackgroundScale,
            )
            .toList(growable: false);

    var scale = transform.scale;
    var isSizeSnapped = false;
    if (snapScale) {
      final held = targets
          .where(
            (target) =>
                target.axis == _lockedSizeAxis &&
                (scale - target.scale).abs() * target.extent <=
                    releaseThreshold,
          )
          .firstOrNull;
      if (held != null) {
        scale = held.scale;
        isSizeSnapped = true;
      } else {
        _lockedSizeAxis = null;
        double? nearestDistance;
        for (final target in targets) {
          final distance =
              (transform.scale - target.scale).abs() * target.extent;
          if (distance <= enterThreshold &&
              (nearestDistance == null || distance < nearestDistance)) {
            nearestDistance = distance;
            scale = target.scale;
            _lockedSizeAxis = target.axis;
            isSizeSnapped = true;
          }
        }
      }
    } else {
      _lockedSizeAxis = null;
    }

    _isCenterXLocked =
        transform.offsetX.abs() * frameSize.width <=
        (_isCenterXLocked ? releaseThreshold : enterThreshold);
    _isCenterYLocked =
        transform.offsetY.abs() * frameSize.height <=
        (_isCenterYLocked ? releaseThreshold : enterThreshold);

    return StoryCardPhotoSnapResult(
      transform: transform.copyWith(
        scale: scale,
        offsetX: _isCenterXLocked ? 0 : transform.offsetX,
        offsetY: _isCenterYLocked ? 0 : transform.offsetY,
      ),
      isWidthSnapped:
          isSizeSnapped && (scale * width - frameSize.width).abs() < 0.0001,
      isHeightSnapped:
          isSizeSnapped && (scale * height - frameSize.height).abs() < 0.0001,
      isCenterXSnapped: _isCenterXLocked,
      isCenterYSnapped: _isCenterYLocked,
    );
  }

  void end() {
    _lockedSizeAxis = null;
    _isCenterXLocked = false;
    _isCenterYLocked = false;
  }
}
