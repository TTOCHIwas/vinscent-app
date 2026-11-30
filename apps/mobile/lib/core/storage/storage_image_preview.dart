import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

TransformOptions? storageImagePreviewTransform({
  required Size sourceSize,
  required Size maximumLogicalSize,
  required double pixelRatio,
}) {
  final scale = math.max(
    maximumLogicalSize.width / sourceSize.width,
    maximumLogicalSize.height / sourceSize.height,
  );
  const interval = 32;
  final height = math.max(
    interval,
    (sourceSize.height * scale * pixelRatio / interval).ceil() * interval,
  );
  if (height >= sourceSize.height) return null;
  return TransformOptions(
    width: (sourceSize.width * height / sourceSize.height).ceil(),
    height: height,
    resize: ResizeMode.contain,
  );
}

class StorageImagePreviewLoader {
  const StorageImagePreviewLoader(this._bucket);

  final StorageFileApi _bucket;

  Future<Uint8List> download(String path, {TransformOptions? transform}) async {
    if (transform != null) {
      try {
        final bytes = await _bucket
            .download(path, transform: transform)
            .timeout(AppConfig.supabaseRpcTimeout);
        if (bytes.isNotEmpty) return bytes;
      } on StorageException catch (error) {
        final status = int.tryParse(error.statusCode ?? '');
        if (status != 400 && status != 404) rethrow;
      }
    }
    return _bucket.download(path).timeout(AppConfig.supabaseRpcTimeout);
  }
}
