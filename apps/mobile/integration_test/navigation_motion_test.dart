// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/app/router.dart';
import 'package:vinscent/core/presentation/widgets/app_back_button.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/features/calendar/presentation/calendar_screen.dart';
import 'package:vinscent/features/calendar/presentation/couple_calendar_event_editor_screen.dart';
import 'package:vinscent/features/home/presentation/home_screen.dart';
import 'package:vinscent/features/story_loops/presentation/story_card_editor_screen.dart';

import '../test/support/navigation_motion_test_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> waitForCamera(WidgetTester tester) async {
    for (var attempt = 0; attempt < 15; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      if (find.byType(CameraPreview).evaluate().isNotEmpty) return;
    }
    fail('실제 카메라 미리보기가 준비되지 않았습니다.');
  }

  testWidgets('실제 앱 경로의 일정 시트·입력 보호·카메라 제스처가 동작한다', (tester) async {
    await tester.runAsync(AppGlassSurface.precache);
    await tester.pumpWidget(navigationMotionTestApp());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationMotionTestApp)),
    );
    final router = container.read(appRouterProvider);
    router.go('/calendar');
    await tester.pumpAndSettle();
    final calendarState = tester.state(find.byType(CalendarScreen));

    await binding.watchPerformance(() async {
      await tester.tap(find.byKey(const Key('calendar-add-event')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar-event-close')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)),
      );
      await tester.pumpAndSettle();
    }, reportKey: 'calendar_motion');

    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    await binding.takeScreenshot('calendar-before-sheet');
    await tester.tap(find.byKey(const Key('calendar-add-event')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    await binding.takeScreenshot('calendar-sheet-opening');
    await tester.pumpAndSettle();
    final close = find.byKey(const Key('calendar-event-close'));
    final headerOrigin = tester.getCenter(close);
    expect(headerOrigin.dy, greaterThan(40));
    await binding.takeScreenshot('calendar-task-sheet');
    final shortDrag = await tester.startGesture(
      headerOrigin + const Offset(80, 0),
    );
    await shortDrag.moveBy(const Offset(0, 75));
    await tester.pump(const Duration(milliseconds: 200));
    await shortDrag.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(close).dy, closeTo(headerOrigin.dy, 1));

    final title = find.byKey(const Key('calendar-event-title-field'));
    await tester.tap(title);
    final editable = tester.state<EditableTextState>(
      find.descendant(of: title, matching: find.byType(EditableText)),
    );
    editable.requestKeyboard();
    editable.updateEditingValue(
      const TextEditingValue(
        text: '함께 산책',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(title).controller!.text, '함께 산책');
    await binding.takeScreenshot('calendar-sheet-keyboard');
    await tester.dragFrom(
      headerOrigin + const Offset(80, 0),
      const Offset(0, 500),
    );
    await tester.pumpAndSettle();
    expect(find.text('작성 중인 일정을 나갈까요?'), findsOneWidget);
    await binding.takeScreenshot('calendar-dismiss-protection');
    await tester.tap(find.text('계속 작성'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(title).controller!.text, '함께 산책');
    await tester.tap(find.byKey(const Key('calendar-event-next')));
    await tester.pumpAndSettle();
    final canvas = find.byKey(const Key('calendar-event-drawing-canvas'));
    final drawingHeaderY = tester
        .getCenter(find.byKey(const Key('calendar-event-save')))
        .dy;
    await tester.dragFrom(tester.getCenter(canvas), const Offset(70, 90));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byKey(const Key('calendar-event-save'))).dy,
      closeTo(drawingHeaderY, 1),
    );
    await binding.takeScreenshot('calendar-sheet-drawing');
    await tester.tap(
      find.descendant(
        of: find.byType(CoupleCalendarEventEditorScreen),
        matching: find.byType(AppBackButton),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(close);
    await tester.pumpAndSettle();
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(CalendarScreen)), same(calendarState));

    router.go('/home');
    await tester.pumpAndSettle();
    final home = tester.element(find.byType(HomeScreen));
    await tester.tap(find.byKey(const Key('home-story-add-button')));
    await tester.pumpAndSettle();
    expect(find.byType(StoryCardEditorScreen), findsOneWidget);
    await waitForCamera(tester);
    await binding.takeScreenshot('camera-from-add-button');
    for (
      var attempt = 0;
      attempt < 4 && find.byType(StoryCardEditorScreen).evaluate().isNotEmpty;
      attempt++
    ) {
      await tester.tap(find.byKey(const ValueKey('story-card-camera-close')));
      await tester.pumpAndSettle();
    }
    expect(tester.element(find.byType(HomeScreen)), same(home));

    final viewport = tester.view.physicalSize / tester.view.devicePixelRatio;
    final start = Offset(viewport.width * 0.2, viewport.height * 0.45);
    final cancelled = await tester.startGesture(start);
    await cancelled.moveBy(const Offset(110, 0));
    await tester.pump();
    await binding.takeScreenshot('camera-drag-preview');
    await cancelled.moveBy(const Offset(-100, 0));
    await tester.pump(const Duration(milliseconds: 250));
    await cancelled.up();
    await tester.pumpAndSettle();
    expect(find.byType(StoryCardEditorScreen), findsNothing);

    await binding.watchPerformance(() async {
      await tester.dragFrom(start, Offset(viewport.width * 0.55, 0));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)),
      );
      await tester.pumpAndSettle();
    }, reportKey: 'camera_motion');
    expect(find.byType(StoryCardEditorScreen), findsOneWidget);
    await waitForCamera(tester);
    await binding.takeScreenshot('camera-from-swipe');
    for (
      var attempt = 0;
      attempt < 4 && find.byType(StoryCardEditorScreen).evaluate().isNotEmpty;
      attempt++
    ) {
      await tester.tap(find.byKey(const ValueKey('story-card-camera-close')));
      await tester.pumpAndSettle();
    }
    expect(tester.element(find.byType(HomeScreen)), same(home));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
