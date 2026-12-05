// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/presentation/widgets/app_network_image.dart';
import '../../../../core/storage/storage_image_preview.dart';
import '../../../story_loops/data/story_loop_card_preview.dart';
import '../../data/calendar_card_preview_loader.dart';

ImageProvider? calendarCardNetworkImage({
  required StoryLoopCardPreview card,
  required Size maximumLogicalSize,
  required double pixelRatio,
}) {
  if (!AppConfig.calendarStorageImageTransforms ||
      !AppConfig.isSupabaseConfigured ||
      card.previewUrl != null ||
      card.previewPath.isEmpty) {
    return null;
  }
  final client = Supabase.instance.client;
  final userId = client.auth.currentUser?.id;
  if (userId == null) return null;

  final sourceSize = card.cardType.previewSizeFor(card.layoutVersion);
  final transform = calendarCardPreviewTransform(
    sourceSize: sourceSize,
    maximumLogicalSize: maximumLogicalSize,
    pixelRatio: pixelRatio,
  );
  final cacheKey =
      'calendar-card/$userId/${transform?.height}/${card.previewPath}';
  return AppNetworkImage.withLoader(cacheKey, () {
    final loader = CalendarCardPreviewLoader(
      client.storage.from('story-cards'),
    );
    return loader.download(card.previewPath, transform: transform);
  });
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
