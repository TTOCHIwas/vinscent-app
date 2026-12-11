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
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('태블릿 실제 카메라의 세로 도구와 위아래 전환을 확인한다', (tester) async {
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
      axis ??= rect.center.dx;
      expect(rect.size, const Size.square(54));
      expect(rect.center.dx, axis);
      expect(rect.top, greaterThan(previousBottom));
      expect(rect.overlaps(frame), isFalse);
      expect(button.hitTestable(), findsOneWidget);
      previousBottom = rect.bottom;
    }
    await binding.takeScreenshot('responsive-camera-back');
    final preview = find.byKey(const ValueKey('story-card-camera-preview'));
    await tester.drag(preview, const Offset(0, -140));
    await _waitForCamera(tester, differentFrom: initialDirection);
    await binding.takeScreenshot('responsive-camera-front');
    await tester.drag(preview, const Offset(0, 140));
    await _waitForCamera(tester, equalTo: initialDirection);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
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
