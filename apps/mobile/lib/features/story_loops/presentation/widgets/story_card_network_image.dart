// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/presentation/widgets/app_network_image.dart';
import '../../../../core/storage/storage_image_preview.dart';
import '../../../../core/storage/image_bytes_cache.dart';
import '../../data/story_loop_card_preview.dart';

ImageProvider? homeStoryCardNetworkImage({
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

ImageProvider? storyCardSizedNetworkImage({
  required String previewPath,
  required String? previewUrl,
  required Size sourceSize,
  required Size maximumLogicalSize,
  required double pixelRatio,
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
  final transform = storageImagePreviewTransform(
    sourceSize: sourceSize,
    maximumLogicalSize: maximumLogicalSize,
    pixelRatio: pixelRatio,
  );
  return AppNetworkImage.withLoader(
    'story-card/$userId/${transform?.height ?? 'original'}/$previewPath',
    () =>
        StorageImagePreviewLoader(client.storage.from('story-cards'))
            .download(previewPath, transform: transform),
    cacheGroup: _previewGroup(userId, previewPath),
  );
}

ImageProvider? storyCardCachedPreviewImage({
  required String previewPath,
  required String? previewUrl,
}) {
  if (!AppConfig.calendarStorageImageTransforms ||
      !AppConfig.isSupabaseConfigured ||
      previewUrl != null ||
      previewPath.isEmpty) {
    return null;
  }
  final userId = Supabase.instance.client.auth.currentUser?.id;
  if (userId == null) return null;
  final bytes = ImageBytesCache.shared.peekGroup(
    _previewGroup(userId, previewPath),
  );
  return bytes == null ? null : MemoryImage(bytes);
}

String _previewGroup(String userId, String path) => 'story-card/$userId/$path';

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
    cacheGroup: _previewGroup(userId, previewPath),
  );
}
