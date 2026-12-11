import 'dart:math' as math;

import 'package:flutter/painting.dart';

abstract final class StoryCardCameraLayout {
  static const headerHeight = 56.0;
  static const controlsHeight = 150.0;
  static const gap = 12.0;
  static const frameMargin = 8.0;

  static Rect previewRect({
    required Size viewport,
    required EdgeInsets safeInsets,
    required double aspectRatio,
    Rect? availableRegion,
  }) {
    if (!aspectRatio.isFinite || aspectRatio <= 0) {
      throw ArgumentError.value(aspectRatio, 'aspectRatio');
    }
    var available = Rect.fromLTRB(
      safeInsets.left,
      safeInsets.top,
      viewport.width - safeInsets.right,
      viewport.height - safeInsets.bottom,
    );
    if (availableRegion != null) {
      available = available.intersect(availableRegion);
    }
    if (available.isEmpty) return Rect.zero;
    available = available.deflate(frameMargin);
    if (available.isEmpty) return Rect.zero;
    final width = math.min(available.width, available.height * aspectRatio);
    return Rect.fromCenter(
      center: available.center,
      width: width,
      height: width / aspectRatio,
    );
  }
}
