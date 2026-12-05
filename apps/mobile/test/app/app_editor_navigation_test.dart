// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/app/router.dart';
import 'package:vinscent/features/calendar/presentation/calendar_screen.dart';
import 'package:vinscent/features/home/presentation/home_screen.dart';

import '../support/navigation_motion_test_app.dart';

void main() {
  testWidgets('실제 라우터의 일정 작성은 캘린더를 유지하고 닫힌다', (tester) async {
    await tester.pumpWidget(navigationMotionTestApp());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationMotionTestApp)),
    );
    final router = container.read(appRouterProvider);
    router.go('/calendar');
    await tester.pumpAndSettle();
    final calendar = tester.state(find.byType(CalendarScreen));
    await tester.tap(find.byKey(const Key('calendar-add-event')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('calendar-event-close')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('calendar-event-close'))).dy,
      greaterThan(0),
    );
    await tester.tap(find.byKey(const Key('calendar-event-close')));
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(CalendarScreen)), same(calendar));
    expect(tester.takeException(), isNull);
  });

  testWidgets('실제 라우터의 카메라 진입은 홈을 유지하고 복귀한다', (tester) async {
    await tester.pumpWidget(
      navigationMotionTestApp(
        cameraBuilder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('카메라 닫기'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final home = tester.element(find.byType(HomeScreen));
    await tester.dragFrom(const Offset(80, 280), const Offset(150, 0));
    await tester.pumpAndSettle();
    expect(find.text('카메라 닫기'), findsOneWidget);
    await tester.tap(find.text('카메라 닫기'));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(HomeScreen)), same(home));
    expect(tester.takeException(), isNull);
  });
}
