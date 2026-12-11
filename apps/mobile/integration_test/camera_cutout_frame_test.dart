import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/core/presentation/layout/app_orientation_policy.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_stage.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('실제 컷아웃 휴대폰의 모든 촬영 프레임은 8dp 여백·비율·중앙 유지', (tester) async {
    try {
      await tester.pumpWidget(
        AppOrientationPolicy(
          child: MaterialApp(
            theme: AppTheme.light,
            home: StoryCardCameraStage(
              onBack: () {},
              onImageSelected: (_) {},
              onTextSelected: () {},
              onDrawingSelected: () {},
            ),
          ),
        ),
      );
      for (var attempt = 0; attempt < 80; attempt++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump();
        if (find.byType(CameraPreview).evaluate().length == 1) break;
      }
      expect(find.byType(CameraPreview), findsOneWidget);
      final stage = find.byType(StoryCardCameraStage);
      final media = MediaQuery.of(tester.element(stage));
      expect(media.size.height, greaterThan(media.size.width));
      expect(
        media.displayFeatures.any(
          (f) => f.type == ui.DisplayFeatureType.cutout,
        ),
        isTrue,
      );
      final safe = media.padding.deflateRect(tester.getRect(stage)).deflate(8);
      for (final type in StoryCardType.editorOrder) {
        await tester.tap(find.byKey(const ValueKey('story-card-type-tool')));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(
          find.byKey(
            ValueKey(
              'story-card-camera-type-${type.storageValue.replaceAll('_', '-')}',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        final ratio = StoryCardLayout.fromSize(
          type: type,
          size: type.previewSize,
        ).photoAspectRatio(0);
        final frame = tester.getRect(
          find.byKey(const ValueKey('story-card-camera-crop-guide')),
        );
        final width = math.min(safe.width, safe.height * ratio);
        expect(frame.center.dx, closeTo(safe.center.dx, .001));
        expect(frame.center.dy, closeTo(safe.center.dy, .001));
        expect(frame.width, closeTo(width, .001));
        expect(frame.height, closeTo(width / ratio, .001));
        debugPrint(
          'CUTOUT_FRAME_VERIFIED: ${type.name} '
          'x=${frame.left} y=${frame.top} width=${frame.width} height=${frame.height}',
        );
        await tester.tap(find.byKey(const ValueKey('story-card-camera-close')));
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          tester.getRect(
            find.byKey(const ValueKey('story-card-camera-crop-guide')),
          ),
          frame,
        );
      }
      await tester.tap(find.byKey(const ValueKey('story-card-type-tool')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(
        find.byKey(const ValueKey('story-card-camera-type-full-bleed')),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('story-card-camera-close')));
      await tester.pump(const Duration(milliseconds: 500));
      debugPrint('CUTOUT_FRAME_CAPTURE_READY');
      if (const bool.fromEnvironment('CAMERA_FRAME_CAPTURE_HOLD')) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(seconds: 15)),
        );
      }
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
    }
  });
}
