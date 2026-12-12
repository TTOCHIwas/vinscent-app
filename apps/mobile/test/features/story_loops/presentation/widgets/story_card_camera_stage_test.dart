import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:camera/camera.dart' show CameraImage, CameraPreview;
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart'
    as picker;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/features/story_loops/application/story_card_camera_selection.dart';
import 'package:vinscent/features/story_loops/application/story_card_face_detector.dart';
import 'package:vinscent/features/story_loops/application/story_card_face_effect.dart';
import 'package:vinscent/features/story_loops/data/story_card_film_look.dart';
import 'package:vinscent/features/story_loops/data/story_card_camera_preference_store.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_stage.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_controller.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_layout.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_type_icon.dart';

void main() {
  final window = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .implicitView!;
  setUp(() {
    window.devicePixelRatio = 1;
    window.physicalSize = const Size(560, 600);
  });
  tearDown(() {
    window.resetPhysicalSize();
    window.resetDevicePixelRatio();
  });

  late CameraPlatform originalPlatform;
  late _FakeCameraPlatform cameraPlatform;

  setUp(() {
    originalPlatform = CameraPlatform.instance;
    cameraPlatform = _FakeCameraPlatform();
    CameraPlatform.instance = cameraPlatform;
  });

  tearDown(() {
    cameraPlatform.close();
    CameraPlatform.instance = originalPlatform;
  });

  for (final size in [const Size(411, 891), const Size(891, 411)]) {
    for (final featureType in [
      ui.DisplayFeatureType.cutout,
      ui.DisplayFeatureType.fold,
    ]) {
      testWidgets('분리하지 않는 $featureType 화면에서도 프레임은 최대 크기·중앙 유지: $size', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        final portrait = size.height > size.width;
        final insets = portrait
            ? const EdgeInsets.only(top: 39, bottom: 9)
            : const EdgeInsets.only(left: 39, bottom: 9);
        await tester.pumpWidget(
          _subject(
            safeInsets: insets,
            guideAspectRatio: .8,
            displayFeatures: [
              ui.DisplayFeature(
                bounds: featureType == ui.DisplayFeatureType.cutout
                    ? portrait
                          ? Rect.fromLTWH(size.width / 2 - 11, 0, 22, 39)
                          : Rect.fromLTWH(0, size.height / 2 - 11, 39, 22)
                    : Rect.fromLTWH(size.width / 2, 0, 0, size.height),
                type: featureType,
                state: featureType == ui.DisplayFeatureType.cutout
                    ? ui.DisplayFeatureState.unknown
                    : ui.DisplayFeatureState.postureFlat,
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        final safe = Rect.fromLTRB(
          insets.left,
          insets.top,
          size.width - insets.right,
          size.height - insets.bottom,
        ).deflate(8);
        final expectedWidth = math.min(safe.width, safe.height * .8);
        void expectFullFrame() {
          final frame = tester.getRect(
            find.byKey(const ValueKey('story-card-camera-crop-guide')),
          );
          expect(frame.center.dx, closeTo(safe.center.dx, .001));
          expect(frame.center.dy, closeTo(safe.center.dy, .001));
          expect(frame.width, closeTo(expectedWidth, .001));
          expect(frame.height, closeTo(expectedWidth / .8, .001));
        }

        expectFullFrame();
        await tester.tap(find.byKey(const ValueKey('story-card-type-tool')));
        await tester.pumpAndSettle();
        if (portrait) expectFullFrame();
        await tester.tap(find.byKey(const ValueKey('story-card-camera-close')));
        await tester.pumpAndSettle();
        expectFullFrame();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('가로 카메라의 보조 버튼은 같은 크기의 세로 열을 사용한다', (tester) async {
    tester.view.physicalSize = const Size(1240, 790);
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();
    final buttons = [
      for (final name in [
        'story-card-type-tool',
        'story-card-camera-more-tools',
        'story-card-camera-gallery',
        'story-card-camera-switch',
      ])
        find.byKey(ValueKey(name)),
    ];
    final axis = tester.getCenter(buttons.first).dx;
    var previousBottom = 0.0;
    for (final button in buttons) {
      final rect = tester.getRect(button);
      expect(rect.size, const Size.square(54));
      expect(rect.center.dx, axis);
      expect(rect.top, greaterThan(previousBottom));
      previousBottom = rect.bottom;
    }
  });

  testWidgets('태블릿 가로 미리보기에서 위아래 스와이프는 모두 카메라를 전환한다', (tester) async {
    tester.view.physicalSize = const Size(1240, 790);
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();
    final preview = find.byKey(const ValueKey('story-card-camera-preview'));
    for (final dy in [-140.0, 140.0]) {
      await tester.drag(preview, Offset(0, dy));
      await tester.pumpAndSettle();
    }
    expect(cameraPlatform.createdCameras, [
      _FakeCameraPlatform.backCamera,
      _FakeCameraPlatform.frontCamera,
      _FakeCameraPlatform.backCamera,
    ]);
  });

  for (final hinge in [
    const Rect.fromLTWH(610, 0, 20, 790),
    const Rect.fromLTWH(0, 380, 1240, 20),
  ]) {
    testWidgets('landscape camera avoids separating feature $hinge', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1240, 790);
      await tester.pumpWidget(
        _subject(
          displayFeatures: [
            ui.DisplayFeature(
              bounds: hinge,
              type: ui.DisplayFeatureType.hinge,
              state: ui.DisplayFeatureState.postureHalfOpened,
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      final frame = tester.getRect(
        find.byKey(const ValueKey('story-card-camera-crop-guide')),
      );
      expect(frame.overlaps(hinge), isFalse);
      for (final key in [
        'story-card-type-tool',
        'story-card-camera-capture',
        'story-card-camera-more-tools',
        'story-card-camera-switch',
      ]) {
        expect(
          tester.getRect(find.byKey(ValueKey(key))).overlaps(hinge),
          isFalse,
          reason: key,
        );
        expect(
          frame.overlaps(tester.getRect(find.byKey(ValueKey(key)))),
          isFalse,
          reason: '$key covers framing',
        );
      }
      await tester.tap(find.byKey(const ValueKey('story-card-type-tool')));
      await tester.pumpAndSettle();
      expect(
        tester
            .getRect(
              find.byKey(const ValueKey('story-card-camera-type-selector')),
            )
            .overlaps(hinge),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('전면과 후면 모두 16대9 1080p급으로 촬영을 요청한다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-card-camera-switch')));
    await tester.pumpAndSettle();

    expect(cameraPlatform.requestedResolutions, [
      ResolutionPreset.veryHigh,
      ResolutionPreset.veryHigh,
    ]);
  });

  testWidgets('촬영 사진 처리가 끝날 때까지 중복 촬영을 막는다', (tester) async {
    final processing = Completer<void>();
    var selections = 0;
    await tester.pumpWidget(
      _subject(
        onImageSelected: (_) {
          selections++;
          return processing.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    final capture = find.byKey(const ValueKey('story-card-camera-capture'));
    await tester.tap(capture);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(capture);
    await tester.pump(const Duration(milliseconds: 100));

    expect(selections, 1);
    processing.complete();
    await tester.pumpAndSettle();
    await tester.tap(capture);
    await tester.pumpAndSettle();
    expect(selections, 2);
  });

  testWidgets('갤러리 사진 처리 중에는 셔터로 다른 사진을 끼워 넣지 않는다', (tester) async {
    final originalPicker = picker.ImagePickerPlatform.instance;
    picker.ImagePickerPlatform.instance = _FakeImagePickerPlatform();
    addTearDown(() => picker.ImagePickerPlatform.instance = originalPicker);
    final processing = Completer<void>();
    var selections = 0;
    await tester.pumpWidget(
      _subject(
        onImageSelected: (_) {
          selections++;
          return processing.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-card-camera-gallery')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('story-card-camera-capture')));
    await tester.pump(const Duration(milliseconds: 100));

    expect(selections, 1);
    processing.complete();
    await tester.pumpAndSettle();
  });

  for (final fromGallery in [false, true]) {
    testWidgets('${fromGallery ? '갤러리' : '촬영'} 파일 준비 중 화면을 닫으면 결과를 전달하지 않는다', (
      tester,
    ) async {
      final file = _DelayedReadXFile();
      if (fromGallery) {
        final originalPicker = picker.ImagePickerPlatform.instance;
        picker.ImagePickerPlatform.instance = _FakeImagePickerPlatform(
          file: file,
        );
        addTearDown(() => picker.ImagePickerPlatform.instance = originalPicker);
      } else {
        cameraPlatform.captureFile = file;
      }
      final selections = <StoryCardCameraSelection>[];
      await tester.pumpWidget(_subject(onImageSelected: selections.add));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          ValueKey(
            fromGallery
                ? 'story-card-camera-gallery'
                : 'story-card-camera-capture',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(file.started, isTrue);

      await tester.pumpWidget(const SizedBox());
      file.result.complete(image.encodeJpg(image.Image(width: 80, height: 40)));
      await tester.pumpAndSettle();

      expect(selections, isEmpty);
    });
  }

  testWidgets('카메라 영상 하나를 화면에 이어 보여주고 촬영 프레임 비율은 유지한다', (tester) async {
    await tester.pumpWidget(_subject(initialCardType: StoryCardType.polaroid));
    await tester.pumpAndSettle();
    final stage = tester.getRect(find.byType(StoryCardCameraStage));
    final frame = tester.getRect(
      find.byKey(const ValueKey('story-card-camera-crop-guide')),
    );
    final expected = StoryCardCameraLayout.previewRect(
      viewport: stage.size,
      safeInsets: EdgeInsets.zero,
      aspectRatio: 1,
    );

    expect(frame.center.dx, closeTo(stage.center.dx, 0.001));
    expect(frame.center.dy, closeTo(expected.center.dy, 0.001));
    expect(frame.width, closeTo(expected.width, 0.001));
    expect(frame.height, closeTo(expected.width, 0.001));
    final preview = tester.widget<CameraPreview>(find.byType(CameraPreview));
    final rawSize = preview.controller.value.previewSize!;
    final uprightSize = Size(rawSize.height, rawSize.width);
    final scale = math.max(
      stage.width / uprightSize.width,
      stage.height / uprightSize.height,
    );
    final imageRect = tester.getRect(find.byType(CameraPreview));
    expect(imageRect.center.dx, closeTo(stage.center.dx, 0.001));
    expect(imageRect.center.dy, closeTo(stage.center.dy, 0.001));
    expect(imageRect.width, closeTo(uprightSize.width * scale, 0.001));
    expect(imageRect.height, closeTo(uprightSize.height * scale, 0.001));
    expect(find.byType(CameraPreview), findsOneWidget);
    expect(imageRect.contains(frame.topLeft), isTrue);
    expect(imageRect.contains(frame.bottomRight), isTrue);
  });

  testWidgets('같은 카메라 영상에서 프레임 밖만 약하게 어둡게 표시한다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    cameraPlatform.previewColor = Colors.white;
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: _subject(initialCardType: StoryCardType.polaroid),
      ),
    );
    await tester.pumpAndSettle();
    final frame = tester.getRect(
      find.byKey(const ValueKey('story-card-camera-crop-guide')),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(boundaryKey),
    );
    await tester.runAsync(() async {
      final screenshot = await boundary.toImage();
      try {
        final pixels = (await screenshot.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int redAt(Offset point) => pixels.getUint8(
          (point.dy.floor() * screenshot.width + point.dx.floor()) * 4,
        );
        expect(redAt(frame.center), 255);
        expect(
          redAt(Offset(frame.center.dx, frame.top - 24)),
          inInclusiveRange(198, 200),
        );
        expect(
          redAt(Offset(frame.center.dx, frame.bottom + 24)),
          inInclusiveRange(198, 200),
        );
      } finally {
        screenshot.dispose();
      }
    });
  });

  testWidgets('촬영 격자는 기본으로 꺼지고 켜면 촬영 프레임 안에만 표시한다', (tester) async {
    final store = _MemoryCameraPreferences();
    await tester.pumpWidget(_subject(preferenceStore: store));
    await tester.pumpAndSettle();

    final grid = find.byKey(const ValueKey('story-card-camera-grid'));
    expect(grid, findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-grid-toggle')),
    );
    await tester.pumpAndSettle();

    expect(store.enabled, isTrue);
    expect(grid, findsOneWidget);
    expect(
      tester.getRect(grid),
      tester.getRect(
        find.byKey(const ValueKey('story-card-camera-crop-guide')),
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-grid-toggle')),
    );
    await tester.pumpAndSettle();
    expect(grid, findsNothing);
    expect(store.enabled, isFalse);
  });

  testWidgets('촬영 화면을 다시 열면 마지막 격자 선택을 복원한다', (tester) async {
    final store = _MemoryCameraPreferences();
    await tester.pumpWidget(_subject(preferenceStore: store));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-grid-toggle')),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _subject(preferenceStore: store, guideAspectRatio: 1),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('story-card-camera-grid')),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('story-card-camera-grid')))
          .aspectRatio,
      1,
    );
  });

  testWidgets('격자 저장에 실패하면 이전 선택으로 복원하고 오류를 알린다', (tester) async {
    final store = _MemoryCameraPreferences()..failWrites = true;
    await tester.pumpWidget(_subject(preferenceStore: store));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-grid-toggle')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('story-card-camera-grid')), findsNothing);
    expect(find.text('격자 설정을 저장하지 못했어요.'), findsOneWidget);
  });

  testWidgets('전면 촬영만 미리보기와 같은 방향의 저장을 요청한다', (tester) async {
    final selections = <StoryCardCameraSelection>[];
    await tester.pumpWidget(_subject(onImageSelected: selections.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-card-camera-capture')));
    await tester.pumpAndSettle();

    expect(selections.single.mirrorHorizontally, isFalse);
    expect(selections.single.framing, isNotNull);

    final guideRect = tester.getRect(
      find.byKey(const ValueKey('story-card-camera-crop-guide')),
    );
    final stage = tester.getRect(find.byType(StoryCardCameraStage));
    expect(selections.single.framing!.viewportSize, stage.size);
    expect(
      selections.single.framing!.frameRect,
      guideRect.shift(-stage.topLeft),
    );
    expect(
      selections.single.framing!.frameSize,
      tester.getSize(
        find.byKey(const ValueKey('story-card-camera-crop-guide')),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('story-card-camera-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-card-camera-capture')));
    await tester.pumpAndSettle();

    expect(selections.last.mirrorHorizontally, isTrue);
    expect(selections, hasLength(2));
  });

  testWidgets('촬영 프레임의 초점 좌표를 전체 카메라 영상 좌표로 변환한다', (tester) async {
    await tester.pumpWidget(_subject(initialCardType: StoryCardType.polaroid));
    await tester.pumpAndSettle();
    final point = tester.getCenter(
      find.byKey(const ValueKey('story-card-camera-crop-guide')),
    );
    final imageRect = tester.getRect(find.byType(CameraPreview));
    await tester.tapAt(point);
    await tester.pump();

    expect(
      cameraPlatform.focusPoints.single.x,
      closeTo((point.dx - imageRect.left) / imageRect.width, 0.00001),
    );
    expect(
      cameraPlatform.focusPoints.single.y,
      closeTo((point.dy - imageRect.top) / imageRect.height, 0.00001),
    );
  });

  testWidgets('프레임 밖의 영상은 초점 영역으로 사용하지 않는다', (tester) async {
    await tester.pumpWidget(_subject(initialCardType: StoryCardType.polaroid));
    await tester.pumpAndSettle();
    final frame = tester.getRect(
      find.byKey(const ValueKey('story-card-camera-crop-guide')),
    );
    await tester.tapAt(Offset(frame.center.dx, frame.top - 16));
    await tester.pump();
    expect(cameraPlatform.focusPoints, isEmpty);
    expect(cameraPlatform.exposurePoints, isEmpty);
  });

  testWidgets('두 손가락 핀치로 카메라 배율을 변경한다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();

    final preview = find.byKey(const ValueKey('story-card-camera-preview'));
    expect(preview, findsOneWidget);

    final center = tester.getCenter(preview);
    final first = await tester.startGesture(
      center - const Offset(30, 0),
      pointer: 1,
    );
    final second = await tester.startGesture(
      center + const Offset(30, 0),
      pointer: 2,
    );
    await tester.pump();
    await first.moveTo(center - const Offset(90, 0));
    await second.moveTo(center + const Offset(90, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pumpAndSettle();

    expect(cameraPlatform.zoomLevels, isNotEmpty);
    expect(cameraPlatform.zoomLevels.last, greaterThan(1));
    expect(
      cameraPlatform.zoomLevels.every((zoom) => zoom >= 1 && zoom <= 8),
      isTrue,
    );
  });

  testWidgets('Android 얼굴 인식에 필요한 NV21 프레임을 요청한다', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(_subject());
      await tester.pumpAndSettle();

      expect(cameraPlatform.requestedImageFormats, [ImageFormatGroup.nv21]);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('연속 핀치 입력은 최신 배율만 제한된 빈도로 전달한다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();

    final preview = find.byKey(const ValueKey('story-card-camera-preview'));
    final center = tester.getCenter(preview);
    final first = await tester.startGesture(
      center - const Offset(24, 0),
      pointer: 1,
    );
    final second = await tester.startGesture(
      center + const Offset(24, 0),
      pointer: 2,
    );
    await tester.pump();

    for (var index = 0; index < 12; index += 1) {
      final distance = 30.0 + index * 6;
      await first.moveTo(center - Offset(distance, 0));
      await second.moveTo(center + Offset(distance, 0));
    }
    await first.up();
    await second.up();
    await tester.pump(const Duration(milliseconds: 160));

    expect(cameraPlatform.zoomLevels, isNotEmpty);
    expect(cameraPlatform.zoomLevels.length, lessThan(12));
    expect(cameraPlatform.zoomLevels.last, greaterThan(1));
  });

  testWidgets('좌우 스와이프로 필터를 순환하고 이름을 잠시 표시한다', (tester) async {
    StoryCardFilmState? selectedFilm;
    await tester.pumpWidget(
      _subject(onFilmChanged: (film) => selectedFilm = film),
    );
    await tester.pumpAndSettle();

    final preview = find.byKey(const ValueKey('story-card-camera-preview'));
    await tester.drag(preview, const Offset(-140, 0));
    await tester.pump();

    expect(selectedFilm?.look, StoryCardFilmLook.warmth);
    expect(
      find.byKey(const ValueKey('story-card-camera-film-announcement')),
      findsOneWidget,
    );
    expect(find.text('온기'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1200));
    expect(
      find.byKey(const ValueKey('story-card-camera-film-announcement')),
      findsNothing,
    );

    await tester.drag(preview, const Offset(140, 0));
    await tester.pump();
    expect(selectedFilm?.look, StoryCardFilmLook.original);
  });

  testWidgets('위아래 스와이프로 전후면 카메라를 전환한다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();

    final preview = find.byKey(const ValueKey('story-card-camera-preview'));
    await tester.drag(preview, const Offset(0, -140));
    await tester.pumpAndSettle();

    expect(cameraPlatform.createdCameras, [
      _FakeCameraPlatform.backCamera,
      _FakeCameraPlatform.frontCamera,
    ]);
  });

  testWidgets('미리보기를 누르면 초점과 노출 지점을 지정하고 밝기 바를 표시한다', (tester) async {
    StoryCardFilmState? selectedFilm;
    await tester.pumpWidget(
      _subject(onFilmChanged: (film) => selectedFilm = film),
    );
    await tester.pumpAndSettle();

    final preview = find.byKey(const ValueKey('story-card-camera-preview'));
    await tester.tapAt(tester.getCenter(preview));
    await tester.pump();

    expect(cameraPlatform.focusPoints, hasLength(1));
    expect(cameraPlatform.exposurePoints, hasLength(1));
    expect(cameraPlatform.focusPoints.single.x, closeTo(0.5, 0.01));
    expect(cameraPlatform.focusPoints.single.y, closeTo(0.5, 0.01));
    expect(
      find.byKey(const ValueKey('story-card-camera-focus-indicator')),
      findsOneWidget,
    );
    final focusIndicator = find.byKey(
      const ValueKey('story-card-camera-focus-indicator'),
    );
    expect(tester.getSize(focusIndicator), const Size.square(64));
    expect(tester.widget<CustomPaint>(focusIndicator).painter, isNotNull);
    expect(
      find.descendant(of: focusIndicator, matching: find.byType(DecoratedBox)),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('story-card-camera-exposure-slider')),
      findsOneWidget,
    );
    expect(find.byType(Slider), findsNothing);
    expect(find.byIcon(LucideIcons.sun), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('story-card-camera-exposure-slider')),
      const Offset(70, 0),
    );
    await tester.pump(const Duration(milliseconds: 120));

    expect(cameraPlatform.exposureOffsets, isNotEmpty);
    expect(cameraPlatform.exposureOffsets.last, greaterThan(0));
    expect(selectedFilm, isNull);
  });

  testWidgets('전환 버튼으로 후면 카메라에서 전면 카메라로 바꾼다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();

    expect(cameraPlatform.createdCameras, [_FakeCameraPlatform.backCamera]);

    await tester.tap(find.byKey(const ValueKey('story-card-camera-switch')));
    await tester.pumpAndSettle();

    expect(cameraPlatform.createdCameras, [
      _FakeCameraPlatform.backCamera,
      _FakeCameraPlatform.frontCamera,
    ]);
    expect(cameraPlatform.disposedCameraIds, contains(1));
  });

  testWidgets('앱 복귀 후에도 전환한 전면 카메라를 유지한다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-card-camera-switch')));
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(cameraPlatform.createdCameras, [
      _FakeCameraPlatform.backCamera,
      _FakeCameraPlatform.frontCamera,
      _FakeCameraPlatform.frontCamera,
    ]);
  });

  group('카메라 초기화 순서', () {
    testWidgets('진행 중인 동일 초기화 요청은 같은 완료를 기다린다', (tester) async {
      final controller = StoryCardCameraController();
      cameraPlatform.permissionGate = Completer<void>();
      final first = controller.initialize();
      await tester.pump();
      final second = controller.initialize();
      expect(identical(first, second), isTrue);
      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();
      await Future.wait([first, second]);

      expect(cameraPlatform.createdCameras.length, 1);
      expect(controller.controller?.value.isInitialized, isTrue);
      expect(controller.isInitializing, isFalse);
      controller.dispose();
      await tester.pumpAndSettle();
    });

    testWidgets('실패한 초기화 이후에도 같은 컨트롤러에서 다시 시작한다', (tester) async {
      final controller = StoryCardCameraController();
      cameraPlatform.denyPermission = true;
      final denied = controller.initialize();
      await tester.pumpAndSettle();
      await denied;
      expect(controller.error, isA<CameraException>());
      expect(controller.isInitializing, isFalse);

      cameraPlatform.denyPermission = false;
      final allowed = controller.initialize();
      await tester.pumpAndSettle();
      await allowed;
      expect(controller.error, isNull);
      expect(controller.controller?.value.isInitialized, isTrue);
      controller.dispose();
      await tester.pumpAndSettle();
    });

    testWidgets('권한 대기 중 복귀해도 요청 하나로 미리보기를 연다', (tester) async {
      cameraPlatform.permissionGate = Completer<void>();
      await tester.pumpWidget(_subject());
      await tester.pump();
      expect(cameraPlatform.createdCameras, [_FakeCameraPlatform.backCamera]);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(cameraPlatform.createdCameras.length, 1);

      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CameraPreview), findsOneWidget);
      expect(cameraPlatform.isPreviewBound, isTrue);
      expect(cameraPlatform.disposedCameraIds, isEmpty);
    });

    testWidgets('복귀 직전 권한 응답이 와도 완성된 카메라를 유지한다', (tester) async {
      cameraPlatform.permissionGate = Completer<void>();
      await tester.pumpWidget(_subject());
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(cameraPlatform.createdCameras.length, 1);
      expect(cameraPlatform.isPreviewBound, isTrue);
      expect(find.byType(CameraPreview), findsOneWidget);
    });

    testWidgets('권한 거부는 자동 재요청하지 않고 다음 진입에서 회복한다', (tester) async {
      cameraPlatform.permissionGate = Completer<void>();
      cameraPlatform.denyPermission = true;
      await tester.pumpWidget(_subject());
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();

      expect(cameraPlatform.createdCameras.length, 1);
      expect(find.byType(CameraPreview), findsNothing);
      expect(find.textContaining('카메라를 사용할 수 없어요.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      cameraPlatform.denyPermission = false;
      await tester.pumpWidget(_subject());
      await tester.pumpAndSettle();
      expect(cameraPlatform.createdCameras.length, 2);
      expect(find.byType(CameraPreview), findsOneWidget);
      expect(cameraPlatform.isPreviewBound, isTrue);
    });

    testWidgets('복귀 직전 권한이 거부돼도 자동 재요청하지 않는다', (tester) async {
      cameraPlatform.permissionGate = Completer<void>();
      cameraPlatform.denyPermission = true;
      await tester.pumpWidget(_subject());
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(cameraPlatform.createdCameras.length, 1);
      expect(find.byType(CameraPreview), findsNothing);
      expect(find.textContaining('카메라를 사용할 수 없어요.'), findsOneWidget);
    });

    testWidgets('백그라운드에서 권한 응답이 와도 복귀 전까지 열지 않는다', (tester) async {
      cameraPlatform.permissionGate = Completer<void>();
      await tester.pumpWidget(_subject());
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();
      expect(cameraPlatform.createdCameras.length, 1);
      expect(cameraPlatform.isPreviewBound, isFalse);
      expect(find.byType(CameraPreview), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(cameraPlatform.createdCameras.length, 2);
      expect(cameraPlatform.isPreviewBound, isTrue);
      expect(find.byType(CameraPreview), findsOneWidget);
    });

    testWidgets('권한 대기 중 실제 백그라운드 전환은 정리 후 재시작한다', (tester) async {
      cameraPlatform.permissionGate = Completer<void>();
      await tester.pumpWidget(_subject());
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(cameraPlatform.createdCameras.length, 1);

      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();
      expect(cameraPlatform.createdCameras.length, 2);
      expect(cameraPlatform.disposedCameraIds, [1]);
      expect(cameraPlatform.isPreviewBound, isTrue);
      expect(find.byType(CameraPreview), findsOneWidget);
    });

    testWidgets('카메라 해제가 끝나기 전에 새 카메라를 만들지 않는다', (tester) async {
      await tester.pumpWidget(_subject());
      await tester.pumpAndSettle();
      cameraPlatform.disposeGate = Completer<void>();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(cameraPlatform.createdCameras.length, 1);

      cameraPlatform.disposeGate!.complete();
      await tester.pumpAndSettle();
      expect(cameraPlatform.createdCameras.length, 2);
      expect(cameraPlatform.isPreviewBound, isTrue);
      expect(find.byType(CameraPreview), findsOneWidget);
    });

    testWidgets('중지 중 빠른 왕복은 마지막 복귀에 한 번만 시작한다', (tester) async {
      await tester.pumpWidget(_subject());
      await tester.pumpAndSettle();
      cameraPlatform.disposeGate = Completer<void>();
      for (var i = 0; i < 3; i++) {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
      }
      expect(cameraPlatform.createdCameras.length, 1);
      cameraPlatform.disposeGate!.complete();
      await tester.pumpAndSettle();
      expect(cameraPlatform.createdCameras.length, 2);
      expect(cameraPlatform.isPreviewBound, isTrue);
    });

    testWidgets('복귀 대기 중 화면을 닫으면 재시작하지 않는다', (tester) async {
      await tester.pumpWidget(_subject());
      await tester.pumpAndSettle();
      cameraPlatform.disposeGate = Completer<void>();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      cameraPlatform.disposeGate!.complete();
      await tester.pumpAndSettle();

      expect(cameraPlatform.createdCameras.length, 1);
      expect(cameraPlatform.isPreviewBound, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('권한 응답 전에 화면을 닫으면 카메라를 남기지 않는다', (tester) async {
      cameraPlatform.permissionGate = Completer<void>();
      await tester.pumpWidget(_subject());
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      cameraPlatform.permissionGate!.complete();
      await tester.pumpAndSettle();

      expect(cameraPlatform.createdCameras.length, 1);
      expect(cameraPlatform.disposedCameraIds, [1]);
      expect(cameraPlatform.isPreviewBound, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets('화면 $size 촬영 버튼과 미리보기가 겹치지 않는다', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_subject());
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.text_fields), findsNothing);
      expect(find.byIcon(Icons.brush_outlined), findsNothing);
      expect(find.byType(PageView), findsNothing);
      final frame = tester.getRect(
        find.byKey(const ValueKey('story-card-camera-crop-guide')),
      );
      for (final key in [
        'story-card-type-tool',
        'story-card-camera-capture',
        'story-card-camera-more-tools',
        'story-card-camera-grid-toggle',
        'story-card-camera-flash',
        'story-card-camera-gallery',
        'story-card-camera-switch',
      ]) {
        expect(
          frame.overlaps(tester.getRect(find.byKey(ValueKey(key)))),
          isFalse,
          reason: key,
        );
      }
      final left = tester.getCenter(
        find.byKey(const ValueKey('story-card-type-tool')),
      );
      final capture = tester.getCenter(
        find.byKey(const ValueKey('story-card-camera-capture')),
      );
      final right = tester.getCenter(
        find.byKey(const ValueKey('story-card-camera-more-tools')),
      );
      if (size.width > size.height) {
        expect(left.dx, capture.dx);
        expect(right.dx, capture.dx);
        expect(left.dy, lessThan(capture.dy));
        expect(right.dy, greaterThan(capture.dy));
      } else {
        expect(left.dy, capture.dy);
        expect(right.dy, capture.dy);
        expect(capture.dx - left.dx, closeTo(right.dx - capture.dx, .01));
      }
    });
  }
  testWidgets('하단 카메라 조작계를 중앙 셔터 기준으로 대칭 배치한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();

    final gallery = find.byKey(const ValueKey('story-card-camera-gallery'));
    final capture = find.byKey(const ValueKey('story-card-camera-capture'));
    final cameraSwitch = find.byKey(const ValueKey('story-card-camera-switch'));
    final galleryCenter = tester.getCenter(gallery);
    final captureCenter = tester.getCenter(capture);
    final switchCenter = tester.getCenter(cameraSwitch);

    expect(find.byIcon(LucideIcons.image), findsOneWidget);
    expect(find.byIcon(LucideIcons.refreshCcw), findsOneWidget);
    expect(tester.getSize(gallery), const Size.square(54));
    expect(tester.getSize(capture), const Size.square(80));
    expect(tester.getSize(cameraSwitch), const Size.square(54));
    expect(galleryCenter.dx, lessThan(captureCenter.dx));
    expect(switchCenter.dx, greaterThan(captureCenter.dx));
    expect(
      captureCenter.dx - galleryCenter.dx,
      closeTo(switchCenter.dx - captureCenter.dx, 1),
    );
    expect(galleryCenter.dy, greaterThan(captureCenter.dy));
    expect(switchCenter.dy, closeTo(galleryCenter.dy, 1));
  });

  testWidgets('최초 카메라는 기본 사진 카드 비율 가이드를 표시한다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();

    final guide = find.byKey(const ValueKey('story-card-camera-crop-guide'));
    expect(guide, findsOneWidget);
    expect(tester.getSize(guide).aspectRatio, closeTo(4 / 5, 0.01));
  });

  testWidgets('왼쪽 프레임 도구에서 아이콘과 촬영 가이드를 함께 바꾼다', (tester) async {
    StoryCardType? selectedType;
    await tester.pumpWidget(
      _subject(onCardTypeChanged: (type) => selectedType = type),
    );
    await tester.pumpAndSettle();

    final typeTool = find.byKey(const ValueKey('story-card-type-tool'));

    await tester.tap(typeTool);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('story-card-camera-type-selector')),
      findsOneWidget,
    );
    expect(find.byType(StoryCardTypeIcon), findsNWidgets(4));

    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-type-four-cut-strip')),
    );
    await tester.pump();

    expect(selectedType, StoryCardType.fourCutStrip);
    await tester.tap(find.byKey(const ValueKey('story-card-camera-close')));
    await tester.pump();
    final buttonIcon = tester.widget<StoryCardTypeIcon>(
      find.descendant(of: typeTool, matching: find.byType(StoryCardTypeIcon)),
    );
    expect(buttonIcon.type, StoryCardType.fourCutStrip);
    final expectedAspectRatio = StoryCardLayout.fromSize(
      type: StoryCardType.fourCutStrip,
      size: StoryCardType.fourCutStrip.previewSize,
    ).photoAspectRatio(0);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('story-card-camera-crop-guide')))
          .aspectRatio,
      closeTo(expectedAspectRatio, 0.01),
    );
  });

  testWidgets('사진 칸 카메라는 대상 비율 가이드와 임시저장함 진입을 제공한다', (tester) async {
    var draftsPressed = false;
    await tester.pumpWidget(
      _subject(
        guideAspectRatio: 1,
        draftCount: 2,
        onDraftsPressed: () => draftsPressed = true,
      ),
    );
    await tester.pumpAndSettle();

    final close = find.byKey(const ValueKey('story-card-camera-close'));
    final drafts = find.byKey(const ValueKey('story-card-camera-drafts'));
    final guide = find.byKey(const ValueKey('story-card-camera-crop-guide'));
    expect(guide, findsOneWidget);
    expect(tester.getSize(guide).aspectRatio, closeTo(1, 0.01));
    expect(drafts, findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(
      tester.getCenter(drafts).dx,
      greaterThan(tester.getCenter(close).dx),
    );

    await tester.tap(drafts);
    expect(draftsPressed, isTrue);
  });

  for (final viewport in [const Size(412, 891), const Size(891, 412)]) {
    testWidgets('카메라 보조 버튼들이 같은 배경을 공유한다 $viewport', (tester) async {
      window.physicalSize = viewport;
      await tester.pumpWidget(_subject());
      await tester.pumpAndSettle();
      final controls = find.byWidgetPredicate(
        (widget) => widget is AppGlassSurface && widget.shareBackdrop,
      );
      expect(controls.evaluate().length, greaterThanOrEqualTo(2));
      final groups = controls.evaluate().map((element) {
        expect((element.widget as AppGlassSurface).useNativeBackdrop, isTrue);
        return element
            .getInheritedWidgetOfExactType<BackdropGroup>()
            ?.backdropKey;
      }).toSet();
      expect(groups, hasLength(1));
      expect(groups.single, isNotNull);
    });
  }

  testWidgets('필름 도구에서 촬영 전 룩을 선택한다', (tester) async {
    StoryCardFilmState? selectedFilm;
    await tester.pumpWidget(
      _subject(onFilmChanged: (film) => selectedFilm = film),
    );
    await tester.pumpAndSettle();

    final filmTool = find.byKey(const ValueKey('story-card-camera-more-tools'));
    await tester.tap(filmTool);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('story-card-camera-film-selector')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-film-quiet')),
    );
    await tester.pump();

    expect(selectedFilm?.look, StoryCardFilmLook.quiet);
    expect(selectedFilm?.seed, greaterThan(0));
  });

  testWidgets('캐릭터 효과를 선택한 동안만 얼굴을 추적해 미리보기에 표시한다', (tester) async {
    final detector = _FakeStoryCardFaceDetector();
    final character = image.Image(width: 32, height: 32, numChannels: 4);
    image.fill(character, color: image.ColorRgba8(230, 30, 40, 255));
    await tester.pumpWidget(
      _subject(
        faceDetector: detector,
        loadCharacterImage: () async =>
            Uint8List.fromList(image.encodePng(character)),
      ),
    );
    await tester.pumpAndSettle();

    await _openStyleSelector(tester);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('story-card-style-effect-tab')));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-effect-couple-character')),
    );
    await tester.pumpAndSettle();

    expect(cameraPlatform.hasImageStreamListener, isTrue);
    cameraPlatform.emitImage();
    await tester.pump();
    await tester.pump();

    expect(detector.cameraDetectionCount, 1);
    expect(
      find.byKey(const ValueKey('story-card-camera-character-effect')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-effect-none')),
    );
    await tester.pumpAndSettle();

    expect(cameraPlatform.hasImageStreamListener, isFalse);
    expect(
      find.byKey(const ValueKey('story-card-camera-character-effect')),
      findsNothing,
    );
  });

  testWidgets('화면 종료 중 얼굴 감지기 정리 실패가 전역 예외로 새지 않는다', (tester) async {
    final detector = _FakeStoryCardFaceDetector(throwOnClose: true);
    final character = image.Image(width: 32, height: 32, numChannels: 4);
    image.fill(character, color: image.ColorRgba8(230, 30, 40, 255));
    await tester.pumpWidget(
      _subject(
        faceDetector: detector,
        loadCharacterImage: () async =>
            Uint8List.fromList(image.encodePng(character)),
      ),
    );
    await tester.pumpAndSettle();
    await _openStyleSelector(tester);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('story-card-style-effect-tab')));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-effect-couple-character')),
    );
    await tester.pumpAndSettle();
    expect(cameraPlatform.hasImageStreamListener, isTrue);
    cameraPlatform.emitImage();
    await tester.pump();
    await tester.pump();
    expect(detector.cameraDetectionCount, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();

    expect(detector.closeCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('플래시는 off에서 auto로 전환한다', (tester) async {
    await tester.pumpWidget(_subject());
    await tester.pumpAndSettle();

    expect(cameraPlatform.flashModes, [FlashMode.off]);
    await tester.tap(find.byKey(const ValueKey('story-card-camera-flash')));
    await tester.pumpAndSettle();

    expect(cameraPlatform.flashModes, [FlashMode.off, FlashMode.auto]);
  });
}

Future<void> _openStyleSelector(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('story-card-camera-more-tools')));
  await tester.pump();
}

Widget _subject({
  List<ui.DisplayFeature> displayFeatures = const [],
  EdgeInsets? safeInsets,
  StoryCardCameraPreferenceStore? preferenceStore,
  FutureOr<void> Function(StoryCardCameraSelection)? onImageSelected,
  StoryCardType initialCardType = StoryCardType.fullBleed,
  ValueChanged<StoryCardFilmState>? onFilmChanged,
  ValueChanged<StoryCardType>? onCardTypeChanged,
  StoryCardFaceDetector? faceDetector,
  Future<Uint8List?> Function()? loadCharacterImage,
  double? guideAspectRatio,
  int draftCount = 0,
  VoidCallback? onDraftsPressed,
}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        displayFeatures: displayFeatures,
        padding: safeInsets,
        viewPadding: safeInsets,
      ),
      child: child!,
    ),
    home: Scaffold(
      body: StoryCardCameraStage(
        onBack: () {},
        onImageSelected: onImageSelected ?? (_) {},
        preferenceStore: preferenceStore ?? _MemoryCameraPreferences(),
        onFilmChanged: onFilmChanged,
        initialCardType: initialCardType,
        onCardTypeChanged: onCardTypeChanged,
        faceDetector: faceDetector,
        loadCharacterImage: loadCharacterImage,
        guideAspectRatio: guideAspectRatio,
        draftCount: draftCount,
        onDraftsPressed: onDraftsPressed,
        onTextSelected: () {},
        onDrawingSelected: () {},
      ),
    ),
  );
}

class _FakeCameraPlatform extends CameraPlatform {
  static const backCamera = CameraDescription(
    name: 'back',
    lensDirection: CameraLensDirection.back,
    sensorOrientation: 90,
  );
  static const frontCamera = CameraDescription(
    name: 'front',
    lensDirection: CameraLensDirection.front,
    sensorOrientation: 270,
  );

  Completer<void>? permissionGate;
  Completer<void>? disposeGate;
  bool _permissionPending = false;
  bool denyPermission = false;
  bool isPreviewBound = false;
  final createdCameras = <CameraDescription>[];
  final requestedResolutions = <ResolutionPreset?>[];
  XFile? captureFile;
  Color previewColor = Colors.black;
  final disposedCameraIds = <int>[];
  final zoomLevels = <double>[];
  final flashModes = <FlashMode>[];
  final focusPoints = <math.Point<double>>[];
  final exposurePoints = <math.Point<double>>[];
  final exposureOffsets = <double>[];
  final requestedImageFormats = <ImageFormatGroup>[];
  final _imageStream = StreamController<CameraImageData>.broadcast(sync: true);
  var _nextCameraId = 1;

  bool get hasImageStreamListener => _imageStream.hasListener;

  void emitImage() {
    _imageStream.add(
      CameraImageData(
        format: const CameraImageFormat(ImageFormatGroup.nv21, raw: 17),
        planes: [
          CameraImagePlane(
            bytes: Uint8List(24),
            bytesPerRow: 4,
            width: 4,
            height: 4,
          ),
        ],
        height: 4,
        width: 4,
      ),
    );
  }

  void close() {
    for (final gate in [permissionGate, disposeGate]) {
      if (gate != null && !gate.isCompleted) gate.complete();
    }
    unawaited(_imageStream.close());
  }

  @override
  Future<List<CameraDescription>> availableCameras() async {
    return const [backCamera, frontCamera];
  }

  @override
  bool supportsImageStreaming() => true;

  @override
  Stream<CameraImageData> onStreamedFrameAvailable(
    int cameraId, {
    CameraImageStreamOptions? options,
  }) {
    return _imageStream.stream;
  }

  @override
  Future<int> createCamera(
    CameraDescription cameraDescription,
    ResolutionPreset? resolutionPreset, {
    bool enableAudio = false,
  }) async {
    createdCameras.add(cameraDescription);
    requestedResolutions.add(resolutionPreset);
    if (_permissionPending) {
      throw CameraException(
        'CameraPermissionsRequestOngoing',
        'Another request is ongoing and multiple requests cannot be handled at once.',
      );
    }
    final cameraId = _nextCameraId++;
    if (cameraId == 1 && permissionGate != null) {
      _permissionPending = true;
      await permissionGate!.future;
      _permissionPending = false;
    }
    if (denyPermission) {
      throw CameraException('CameraAccessDenied', 'Camera permission denied.');
    }
    return cameraId;
  }

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    requestedImageFormats.add(imageFormatGroup);
    isPreviewBound = true;
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) {
    return Stream.value(
      CameraInitializedEvent(
        cameraId,
        1080,
        1920,
        ExposureMode.auto,
        true,
        FocusMode.auto,
        true,
      ),
    );
  }

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() {
    return Stream.value(
      DeviceOrientationChangedEvent(DeviceOrientation.portraitUp),
    );
  }

  @override
  Future<double> getMinZoomLevel(int cameraId) async => 1;

  @override
  Future<double> getMaxZoomLevel(int cameraId) async => 8;

  @override
  Future<double> getMinExposureOffset(int cameraId) async => -2;

  @override
  Future<double> getMaxExposureOffset(int cameraId) async => 2;

  @override
  Future<double> getExposureOffsetStepSize(int cameraId) async => 0.25;

  @override
  Future<void> setZoomLevel(int cameraId, double zoom) async {
    zoomLevels.add(zoom);
  }

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async {
    flashModes.add(mode);
  }

  @override
  Future<void> setFocusPoint(int cameraId, math.Point<double>? point) async {
    if (point != null) {
      focusPoints.add(point);
    }
  }

  @override
  Future<void> setExposurePoint(int cameraId, math.Point<double>? point) async {
    if (point != null) {
      exposurePoints.add(point);
    }
  }

  @override
  Future<double> setExposureOffset(int cameraId, double offset) async {
    exposureOffsets.add(offset);
    return offset;
  }

  @override
  Widget buildPreview(int cameraId) {
    return ColoredBox(color: previewColor);
  }

  @override
  Future<void> dispose(int cameraId) async {
    if (cameraId >= 0) await disposeGate?.future;
    disposedCameraIds.add(cameraId);
    isPreviewBound = false;
  }

  @override
  Future<XFile> takePicture(int cameraId) async =>
      captureFile ??
      XFile.fromData(
        Uint8List.fromList(image.encodeJpg(image.Image(width: 80, height: 40))),
        name: 'capture.jpg',
      );
}

class _FakeImagePickerPlatform extends picker.ImagePickerPlatform {
  _FakeImagePickerPlatform({this.file});

  final picker.XFile? file;

  @override
  Future<picker.XFile?> getImageFromSource({
    required picker.ImageSource source,
    picker.ImagePickerOptions options = const picker.ImagePickerOptions(),
  }) async =>
      file ??
      picker.XFile.fromData(
        image.encodeJpg(image.Image(width: 80, height: 40)),
        name: 'gallery.jpg',
      );
}

class _DelayedReadXFile extends XFile {
  _DelayedReadXFile() : super('capture.jpg');

  final result = Completer<Uint8List>();
  bool started = false;

  @override
  Future<Uint8List> readAsBytes() {
    started = true;
    return result.future;
  }
}

class _MemoryCameraPreferences implements StoryCardCameraPreferenceStore {
  bool enabled = false;
  bool failWrites = false;

  @override
  Future<bool> readGridEnabled() async => enabled;

  @override
  Future<void> writeGridEnabled(bool value) async {
    if (failWrites) {
      throw StateError('write failed');
    }
    enabled = value;
  }
}

class _FakeStoryCardFaceDetector implements StoryCardFaceDetector {
  _FakeStoryCardFaceDetector({this.throwOnClose = false});

  final bool throwOnClose;
  int cameraDetectionCount = 0;
  int fileDetectionCount = 0;
  int closeCount = 0;

  @override
  Future<List<StoryCardFaceObservation>> detectCameraImage({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation deviceOrientation,
  }) async {
    cameraDetectionCount += 1;
    return const [
      StoryCardFaceObservation(
        normalizedBounds: Rect.fromLTWH(0.3, 0.32, 0.24, 0.28),
      ),
    ];
  }

  @override
  Future<List<StoryCardFaceObservation>> detectFile({
    required String path,
    required Size uprightSize,
  }) async {
    fileDetectionCount += 1;
    return const [
      StoryCardFaceObservation(
        normalizedBounds: Rect.fromLTWH(0.3, 0.2, 0.24, 0.28),
      ),
    ];
  }

  @override
  Future<void> close() async {
    closeCount += 1;
    if (throwOnClose) {
      throw StateError('close failed');
    }
  }
}
