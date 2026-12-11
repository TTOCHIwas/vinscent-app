import 'dart:async';

import 'package:camera/camera.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_stage.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('최초 권한 허용 후 같은 화면에서 카메라가 시작된다', (tester) async {
    final lifecycle = _LifecycleRecorder();
    binding.addObserver(lifecycle);
    addTearDown(() => binding.removeObserver(lifecycle));
    await tester.runAsync(AppGlassSurface.precache);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StoryCardCameraStage(
            onBack: () {},
            onImageSelected: (_) {},
            onTextSelected: () {},
            onDrawingSelected: () {},
          ),
        ),
      ),
    );
    final timer = Stopwatch()..start();
    while (find.byType(CameraPreview).evaluate().isEmpty &&
        timer.elapsed < const Duration(seconds: 90)) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    expect(find.byType(CameraPreview), findsOneWidget);
    final controller = tester
        .widget<CameraPreview>(find.byType(CameraPreview))
        .controller;
    expect(controller.value.isInitialized, isTrue);
    expect(controller.value.hasError, isFalse);
    expect(controller.value.previewSize!.width, greaterThan(0));
    final firstFrame = Completer<CameraImage>();
    await controller.startImageStream((image) {
      if (!firstFrame.isCompleted) firstFrame.complete(image);
    });
    final frame = await tester.runAsync(
      () => firstFrame.future.timeout(const Duration(seconds: 15)),
    );
    await controller.stopImageStream();
    expect(frame!.width, greaterThan(0));
    expect(frame.height, greaterThan(0));
    expect(frame.planes, isNotEmpty);
    binding.reportData ??= {};
    binding.reportData!['firstPermission'] = {
      'elapsedMs': timer.elapsedMilliseconds,
      'cameraId': controller.cameraId,
      'frameWidth': frame.width,
      'frameHeight': frame.height,
      'lifecycle': lifecycle.states.map((state) => state.name).toList(),
    };
    await binding.convertFlutterSurfaceToImage();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('camera-first-permission-ready');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 2)));
}

class _LifecycleRecorder with WidgetsBindingObserver {
  final states = <AppLifecycleState>[];

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => states.add(state);
}
