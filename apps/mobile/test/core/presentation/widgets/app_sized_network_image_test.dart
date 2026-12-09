import 'dart:async';
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_sized_network_image.dart';
import 'package:vinscent/core/presentation/widgets/app_network_image.dart';
import 'package:vinscent/core/presentation/widgets/app_media_reveal.dart';
import 'package:vinscent/core/presentation/widgets/app_image_raster_scale.dart';

import '../../../support/controlled_image_client.dart';

void main() {
  testWidgets(
    'scaled scenes decode enough pixels without changing logical size or device ratio',
    (tester) async {
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final scale in [.5, 1.5]) {
        await tester.pumpWidget(
          MaterialApp(
            home: AppImageRasterScale(
              scale: scale,
              child: AppSizedNetworkImage(
                url: 'https://example.com/scaled.png',
                logicalSize: const Size(40, 50),
                fallbackBuilder: (_) => const Text('fallback'),
              ),
            ),
          ),
        );
        final image = tester.widget<Image>(find.byType(Image));
        final provider = image.image as ResizeImage;
        expect(provider.width, (80 * scale).round());
        expect(provider.height, (100 * scale).round());
        expect(image.width, 40);
        expect(
          MediaQuery.devicePixelRatioOf(tester.element(find.byType(Image))),
          2,
        );
      }
    },
  );

  testWidgets(
    'shows a cached thumbnail until the sized image finishes without replaying reveal',
    (tester) async {
      final bytes = await tester.runAsync(testImageBytes);
      final thumbnail = MemoryImage(bytes!);
      await tester.runAsync(() => waitForImageFrame(thumbnail));
      final pending = Completer<Uint8List>();
      var ready = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: AppSizedNetworkImage(
            url: null,
            imageProvider: AppNetworkImage.withLoader(
              'sized-upgrade-test',
              () => pending.future,
            ),
            placeholderImageProvider: thumbnail,
            logicalSize: const Size(40, 50),
            fallbackBuilder: (_) => const Text('fallback'),
            onImageReady: () => ready++,
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is ResizeImage &&
              (widget.image as ResizeImage).imageProvider == thumbnail,
        ),
        findsOneWidget,
      );
      expect(ready, 0);
      final sizedProvider = tester
          .widget<Image>(find.byType(Image).first)
          .image;
      pending.complete(bytes);
      await tester.runAsync(() => waitForImageFrame(sizedProvider));
      await tester.pump();
      await tester.pump();
      expect(ready, 1);
      expect(
        tester.widget<AppMediaReveal>(find.byType(AppMediaReveal)).animate,
        isFalse,
      );
    },
  );

  testWidgets('decodes a valid image at its rendered pixel size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AppSizedNetworkImage(
          url: 'https://example.com/preview.png',
          logicalSize: const Size(40, 50),
          fallbackBuilder: (_) => const Text('fallback'),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final provider = image.image as ResizeImage;
    expect(image.width, 40);
    expect(image.height, 50);
    expect(provider.width, 80);
    expect(provider.height, 100);
  });

  testWidgets('uses the fallback for an invalid URL', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AppSizedNetworkImage(
          url: 'not-a-network-url',
          logicalSize: const Size(40, 50),
          fallbackBuilder: (_) => const Text('fallback'),
        ),
      ),
    );

    expect(find.text('fallback'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('keeps one cache key while the rendered size changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<Object> pumpImage(Size logicalSize) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AppSizedNetworkImage(
            url: 'https://example.com/preview.png',
            logicalSize: logicalSize,
            cacheLogicalSize: const Size(80, 100),
            gaplessPlayback: true,
            fallbackBuilder: (_) => const Text('fallback'),
          ),
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect(image.width, logicalSize.width);
      expect(image.height, logicalSize.height);
      expect(image.gaplessPlayback, true);
      return image.image.obtainKey(const ImageConfiguration());
    }

    final compactKey = await pumpImage(const Size(40, 50));
    final expandedKey = await pumpImage(const Size(64, 80));

    expect(expandedKey, compactKey);
  });
}
