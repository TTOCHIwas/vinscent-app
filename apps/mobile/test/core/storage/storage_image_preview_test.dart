import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/storage/storage_image_preview.dart';

void main() {
  test(
    'home thumbnail requests enough display pixels without fetching the full original',
    () {
      final transform = storageImagePreviewTransform(
        sourceSize: const Size(800, 1000),
        maximumLogicalSize: const Size(147, 183.75),
        pixelRatio: 3,
      )!;
      expect(transform.width, greaterThanOrEqualTo(147 * 3));
      expect(transform.height, greaterThanOrEqualTo(183.75 * 3));
      expect(transform.width! * transform.height!, lessThan(800 * 1000 / 2));
    },
  );
}
