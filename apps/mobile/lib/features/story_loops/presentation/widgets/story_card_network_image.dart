// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/presentation/widgets/app_network_image.dart';
import '../../../../core/storage/storage_image_preview.dart';
import '../../data/story_loop_card_preview.dart';

ImageProvider? homeStoryCardNetworkImage({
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
  final transform = storageImagePreviewTransform(
    sourceSize: card.cardType.previewSizeFor(card.layoutVersion),
    maximumLogicalSize: maximumLogicalSize,
    pixelRatio: pixelRatio,
  );
  return AppNetworkImage.withLoader(
    'home-card/$userId/${transform?.height}/${card.previewPath}',
    () =>
        StorageImagePreviewLoader(client.storage.from('story-cards'))
            .download(card.previewPath, transform: transform),
  );
}

ImageProvider? storyCardOriginalNetworkImage({
  required String previewPath,
  required String? previewUrl,
}) {
  if (!AppConfig.calendarStorageImageTransforms ||
      !AppConfig.isSupabaseConfigured ||
      previewUrl != null ||
      previewPath.isEmpty) {
    return null;
  }
  final client = Supabase.instance.client;
  final userId = client.auth.currentUser?.id;
  if (userId == null) return null;
  return AppNetworkImage.withLoader(
    'story-card/$userId/original/$previewPath',
    () =>
        StorageImagePreviewLoader(client.storage.from('story-cards'))
            .download(previewPath),
  );
}
