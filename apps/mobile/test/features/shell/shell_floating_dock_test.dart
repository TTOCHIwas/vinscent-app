import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';
import 'package:vinscent/features/shell/presentation/widgets/shell_floating_dock_scope.dart';

void main() {
  for (final size in [const Size(1240, 790), const Size(720, 900)]) {
    testWidgets('홈 독은 화면을 밀지 않고 안전한 오른쪽 하단에 놓인다: $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final hinge = size.width < size.height
          ? const Rect.fromLTWH(350, 0, 20, 900)
          : Rect.zero;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                displayFeatures: [
                  if (!hinge.isEmpty)
                    ui.DisplayFeature(
                      bounds: hinge,
                      type: ui.DisplayFeatureType.hinge,
                      state: ui.DisplayFeatureState.postureHalfOpened,
                    ),
                ],
              ),
              child: child!,
            ),
            home: const AppShell(
              location: '/home',
              child: SizedBox.expand(key: Key('home-content')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final dock = tester.getRect(find.byKey(const Key('shell-floating-dock')));
      expect(dock.width, 72);
      expect(dock.overlaps(hinge), isFalse);
      expect(
        tester.getRect(find.byKey(const Key('home-content'))).width,
        size.width,
      );
      expect(find.byTooltip('뒤로가기'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(1240, 790), const Size(800, 720)]) {
    test('dock stays at the bottom right within system insets in $size', () {
      final media = MediaQueryData(
        size: size,
        padding: const EdgeInsets.fromLTRB(30, 24, 20, 28),
      );
      final rect = ShellFloatingDockLayout.rectFor(media, size);
      expect(rect.right, size.width - 32);
      expect(rect.bottom, size.height - 40);
      expect(rect.size, const Size(72, 196));
    });
  }

  for (final hinge in [
    const Rect.fromLTWH(600, 0, 20, 790),
    const Rect.fromLTWH(0, 560, 1240, 20),
  ]) {
    test('dock avoids hinge and uses the bottom right sub-screen: $hinge', () {
      const size = Size(1240, 790);
      final media = MediaQueryData(
        size: size,
        displayFeatures: [
          ui.DisplayFeature(
            bounds: hinge,
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureHalfOpened,
          ),
        ],
      );
      final rect = ShellFloatingDockLayout.rectFor(media, size);
      expect(rect.overlaps(hinge), isFalse);
      expect(rect.bottom, 778);
      expect(rect.right, 1228);
    });
  }

  testWidgets(
    'short dock scrolls to every tab without expanding its hit area',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(740, 180);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await _pumpShell(tester);
      final dock = find.byKey(const Key('shell-floating-dock'));
      final rect = tester.getRect(dock);
      expect(rect.size, const Size(72, 100));
      expect(find.byIcon(Icons.home_rounded).hitTestable(), findsOneWidget);
      await tester.drag(dock, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(
        find.byIcon(Icons.auto_awesome_rounded).hitTestable(),
        findsOneWidget,
      );
      expect(tester.getRect(dock), rect);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'keyboard hides dock and restores it without replacing the body',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1240, 790);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await _pumpShell(tester);
      final input = find.byType(TextField);
      final dock = tester.element(find.byType(AppBottomBar));
      await tester.enterText(input, '유지할 입력');
      expect(find.byKey(const Key('shell-floating-dock')), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomBar), findsNothing);
      expect(find.text('유지할 입력'), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shell-floating-dock')), findsOneWidget);
      expect(find.text('유지할 입력'), findsOneWidget);
      expect(tester.element(find.byType(AppBottomBar)), same(dock));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('portrait and square windows keep the horizontal dock', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final size in [const Size(790, 1240), const Size(720, 720)]) {
      tester.view.physicalSize = size;
      await _pumpShell(tester);
      expect(find.byKey(const Key('shell-floating-dock')), findsNothing);
      expect(
        tester.widget<AppBottomBar>(find.byType(AppBottomBar)).vertical,
        false,
      );
      expect(tester.takeException(), isNull);
    }
  });
}

Future<void> _pumpShell(WidgetTester tester) async {
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(
        home: AppShell(
          location: '/calendar',
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 200, child: TextField()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
