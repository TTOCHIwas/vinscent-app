// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/storage/storage_image_preview.dart';
import '../../../story_loops/data/story_loop_card_preview.dart';
import '../../../story_loops/presentation/widgets/story_card_network_image.dart';

ImageProvider? calendarCardNetworkImage({
  required StoryLoopCardPreview card,
  required Size maximumLogicalSize,
  required double pixelRatio,
}) {
  return storyCardSizedNetworkImage(
    previewPath: card.previewPath,
    previewUrl: card.previewUrl,
    sourceSize: card.cardType.previewSizeFor(card.layoutVersion),
    maximumLogicalSize: maximumLogicalSize,
    pixelRatio: pixelRatio,
  );
}

TransformOptions? calendarCardPreviewTransform({
  required Size sourceSize,
  required Size maximumLogicalSize,
  required double pixelRatio,
}) {
  return storageImagePreviewTransform(
    sourceSize: sourceSize,
    maximumLogicalSize: maximumLogicalSize,
    pixelRatio: pixelRatio,
  );
}
