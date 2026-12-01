import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../data/story_card_type.dart';

const storyCardEditorViewportInsets = EdgeInsets.only(top: 68, bottom: 72);

class StoryCardEditorGeometry {
  const StoryCardEditorGeometry._({
    required this.canvasRect,
    required this.photoRects,
  });

  factory StoryCardEditorGeometry.fromScreen({
    required Size screenSize,
    required EdgeInsets safeAreaInsets,
    required StoryCardType cardType,
    int layoutVersion = storyCardCurrentLayoutVersion,
  }) {
    final available = Rect.fromLTRB(
      safeAreaInsets.left,
      safeAreaInsets.top + storyCardEditorViewportInsets.top,
      screenSize.width - safeAreaInsets.right,
      screenSize.height -
          safeAreaInsets.bottom -
          storyCardEditorViewportInsets.bottom,
    );
    if (available.isEmpty) {
      return StoryCardEditorGeometry._(
        canvasRect: Rect.zero,
        photoRects: List.filled(cardType.requiredPhotoCount, Rect.zero),
      );
    }
    final canvas = fitCanvasRect(
      available.size,
      cardType.canvasAspectRatioFor(layoutVersion),
    ).shift(available.topLeft);
    final layout = StoryCardLayout.fromSize(
      type: cardType,
      size: canvas.size,
      layoutVersion: layoutVersion,
    );
    return StoryCardEditorGeometry._(
      canvasRect: canvas,
      photoRects: layout.photoRects
          .map((rect) => rect.shift(canvas.topLeft))
          .toList(growable: false),
    );
  }

  final Rect canvasRect;
  final List<Rect> photoRects;

  static Rect fitCanvasRect(Size viewportSize, double aspectRatio) {
    if (!aspectRatio.isFinite || aspectRatio <= 0) {
      throw ArgumentError.value(aspectRatio, 'aspectRatio');
    }
    if (viewportSize.isEmpty) {
      return Rect.zero;
    }
    final width = math.min(
      viewportSize.width,
      viewportSize.height * aspectRatio,
    );
    return Rect.fromCenter(
      center: viewportSize.center(Offset.zero),
      width: width,
      height: width / aspectRatio,
    );
  }
}
