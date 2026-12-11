import 'package:camera/camera.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/core/presentation/layout/app_orientation_policy.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_stage.dart';

import 'floating_dock_visibility_test.dart' as dock;

void main() {
  dock.main();
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('태블릿 실제 카메라의 세로 도구와 위아래 전환을 확인한다', (tester) async {
    final previousErrorHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      debugPrint(
        'CAMERA_UI_ERROR: ${details.exceptionAsString()}\n${details.stack}',
      );
      previousErrorHandler?.call(details);
    };
    try {
      await tester.pumpWidget(
        AppOrientationPolicy(
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: StoryCardCameraStage(
                onBack: () {},
                onImageSelected: (_) {},
                onTextSelected: () {},
                onDrawingSelected: () {},
                onCardTypeChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      await _waitForCamera(tester);
      expect(
        tester.view.physicalSize.width,
        greaterThan(tester.view.physicalSize.height),
      );
      final camera = tester
          .widget<CameraPreview>(find.byType(CameraPreview))
          .controller;
      final initialDirection = camera.description.lensDirection;
      debugPrint('CAMERA_UI_READY: $initialDirection');
      final frame = tester.getRect(
        find.byKey(const ValueKey('story-card-camera-crop-guide')),
      );
      double? axis;
      var previousBottom = 0.0;
      for (final key in [
        'story-card-type-tool',
        'story-card-camera-more-tools',
        'story-card-camera-gallery',
        'story-card-camera-switch',
      ]) {
        final button = find.byKey(ValueKey(key));
        final rect = tester.getRect(button);
        debugPrint(
          'CAMERA_UI_BUTTON: $key x=${rect.left} y=${rect.top} w=${rect.width} h=${rect.height}',
        );
        axis ??= rect.center.dx;
        expect(rect.width, closeTo(54, .001));
        expect(rect.height, closeTo(54, .001));
        expect(rect.center.dx, closeTo(axis, .001));
        expect(rect.top, greaterThan(previousBottom));
        expect(rect.overlaps(frame), isFalse);
        expect(button.hitTestable(), findsOneWidget);
        previousBottom = rect.bottom;
      }
      final preview = find.byKey(const ValueKey('story-card-camera-preview'));
      await tester.drag(preview, const Offset(0, -140));
      await _waitForCamera(tester, differentFrom: initialDirection);
      await tester.drag(preview, const Offset(0, 140));
      await _waitForCamera(tester, equalTo: initialDirection);
      expect(tester.takeException(), isNull);
    } catch (error, stack) {
      debugPrint('CAMERA_UI_FAILURE: $error\n$stack');
      rethrow;
    } finally {
      FlutterError.onError = previousErrorHandler;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
    }
  });
}

Future<void> _waitForCamera(
  WidgetTester tester, {
  CameraLensDirection? differentFrom,
  CameraLensDirection? equalTo,
}) async {
  for (var attempt = 0; attempt < 80; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await tester.pump();
    final previews = find.byType(CameraPreview);
    if (previews.evaluate().length != 1) continue;
    final controller = tester.widget<CameraPreview>(previews).controller;
    final capture = find.byKey(const ValueKey('story-card-camera-capture'));
    final captureSemantics = find
        .ancestor(of: capture, matching: find.byType(Semantics))
        .first;
    if (captureSemantics.evaluate().isEmpty ||
        tester.widget<Semantics>(captureSemantics).properties.enabled != true) {
      continue;
    }
    if (!controller.value.isInitialized ||
        controller.description.lensDirection == differentFrom) {
      continue;
    }
    if (equalTo != null && controller.description.lensDirection != equalTo) {
      continue;
    }
    return;
  }
  fail('카메라 초기화 또는 전후면 전환이 20초 안에 완료되지 않았다.');
}
