import 'dart:math' as math;

import 'package:flutter/painting.dart';

abstract final class StoryCardCameraLayout {
  static const headerHeight = 56.0;
  static const controlsHeight = 170.0;
  static const gap = 12.0;

  static Rect previewRect({
    required Size viewport,
    required EdgeInsets safeInsets,
    required double aspectRatio,
  }) {
    if (!aspectRatio.isFinite || aspectRatio <= 0) {
      throw ArgumentError.value(aspectRatio, 'aspectRatio');
    }
    final available = Rect.fromLTRB(
      safeInsets.left + gap,
      safeInsets.top + headerHeight + gap,
      viewport.width - safeInsets.right - gap,
      viewport.height - safeInsets.bottom - controlsHeight - gap,
    );
    if (available.isEmpty) return Rect.zero;
    final width = math.min(available.width, available.height * aspectRatio);
    return Rect.fromCenter(
      center: available.center,
      width: width,
      height: width / aspectRatio,
    );
  }
}
