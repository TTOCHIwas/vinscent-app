import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';
import 'package:vinscent/features/shell/presentation/widgets/shell_tab.dart';

void main() {
  testWidgets('dock shares one glass surface and preserves tab actions', (
    tester,
  ) async {
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AppBottomBar(
            height: 90,
            currentLocation: '/calendar',
            onHomePressed: () => opened.add('home'),
            onCalendarPressed: () => opened.add('calendar'),
            onAiPressed: () => opened.add('ai'),
          ),
        ),
      ),
    );
    final dock = find.byType(AppBottomBar);
    expect(
      find.descendant(of: dock, matching: find.byType(AppGlassSurface)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dock, matching: find.byType(LiquidGlassLayer)),
      findsOneWidget,
    );
    for (final tab in find.byType(ShellTab).evaluate().toList()) {
      await tester.tap(find.byWidget(tab.widget));
      await tester.pumpAndSettle();
    }
    expect(opened, ['home', 'calendar', 'ai']);
  });

  testWidgets('high contrast dock disables backdrop filtering', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(highContrast: true),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AppBottomBar(
              height: 90,
              currentLocation: '/home',
              onHomePressed: () {},
              onCalendarPressed: () {},
              onAiPressed: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.byType(LiquidGlassLayer), findsNothing);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets(
      'cancelled glass tab press keeps navigation idle, reduced motion $reducedMotion',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reducedMotion),
              child: Material(
                child: Center(
                  child: SizedBox(
                    width: 120,
                    height: 64,
                    child: ShellTab(
                      label: '홈',
                      icon: Icons.home_rounded,
                      isSelected: true,
                      onPressed: () => taps++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final tab = find.byType(ShellTab);
        final gesture = await tester.startGesture(tester.getCenter(tab));
        await tester.pump(const Duration(milliseconds: 150));
        final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
        expect(scale.scale, reducedMotion ? 1 : lessThan(1));
        expect(
          scale.duration,
          reducedMotion ? Duration.zero : const Duration(milliseconds: 120),
        );
        await gesture.moveBy(const Offset(200, 0));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(taps, 0);
        expect(
          tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
          1,
        );
        final feedback = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        expect((feedback.decoration! as BoxDecoration).gradient, isNull);
      },
    );
  }

  for (final location in ['/monthly', '/monthly/record']) {
    testWidgets('selects AI for the retrospective location $location', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomBar(
              height: 90,
              currentLocation: location,
              onHomePressed: () {},
              onCalendarPressed: () {},
              onAiPressed: () {},
            ),
          ),
        ),
      );
      final tabs = tester.widgetList<ShellTab>(find.byType(ShellTab)).toList();
      expect(tabs.where((tab) => tab.isSelected).map((tab) => tab.label), [
        'AI',
      ]);
    });
  }
  testWidgets('preserves the Android dock gap above the system inset', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.only(bottom: 48),
            viewPadding: EdgeInsets.only(bottom: 48),
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AppBottomBar(
              height: 90,
              currentLocation: '/home',
              onHomePressed: () {},
              onCalendarPressed: () {},
              onAiPressed: () {},
            ),
          ),
        ),
      ),
    );

    final bottomBar = find.byType(AppBottomBar);
    final surface = find.descendant(
      of: bottomBar,
      matching: find.byType(ClipRRect),
    );
    final bottomBarRect = tester.getRect(bottomBar);
    final surfaceRect = tester.getRect(surface);

    expect(bottomBarRect.height, 138);
    expect(surfaceRect.height, 64);
    expect(bottomBarRect.bottom - surfaceRect.bottom, 66);
  });

  testWidgets('uses the iOS system inset as the dock bottom gap', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: MediaQuery(
          data: const MediaQueryData(
            padding: EdgeInsets.only(bottom: 34),
            viewPadding: EdgeInsets.only(bottom: 34),
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AppBottomBar(
              height: 90,
              currentLocation: '/home',
              onHomePressed: () {},
              onCalendarPressed: () {},
              onAiPressed: () {},
            ),
          ),
        ),
      ),
    );

    final bottomBar = find.byType(AppBottomBar);
    final surface = find.descendant(
      of: bottomBar,
      matching: find.byType(ClipRRect),
    );
    final bottomBarRect = tester.getRect(bottomBar);
    final surfaceRect = tester.getRect(surface);

    expect(bottomBarRect.height, 106);
    expect(surfaceRect.height, 64);
    expect(bottomBarRect.bottom - surfaceRect.bottom, 34);
  });

  testWidgets('maintains the iOS system inset while the keyboard is visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: MediaQuery(
          data: const MediaQueryData(
            viewPadding: EdgeInsets.only(bottom: 34),
            viewInsets: EdgeInsets.only(bottom: 300),
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AppBottomBar(
              height: 90,
              currentLocation: '/home',
              onHomePressed: () {},
              onCalendarPressed: () {},
              onAiPressed: () {},
            ),
          ),
        ),
      ),
    );

    final bottomBar = find.byType(AppBottomBar);
    final surface = find.descendant(
      of: bottomBar,
      matching: find.byType(ClipRRect),
    );
    final bottomBarRect = tester.getRect(bottomBar);
    final surfaceRect = tester.getRect(surface);

    expect(bottomBarRect.height, 106);
    expect(surfaceRect.height, 64);
    expect(bottomBarRect.bottom - surfaceRect.bottom, 34);
  });

  testWidgets('updates parent attention indicators without replacing them', (
    tester,
  ) async {
    var showHomeAttention = false;
    var showCalendarAttention = false;
    var showAiAttention = false;
    late StateSetter updateBottomBar;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            updateBottomBar = setState;
            return AppBottomBar(
              height: 90,
              currentLocation: '/home',
              showHomeAttention: showHomeAttention,
              showCalendarAttention: showCalendarAttention,
              showAiAttention: showAiAttention,
              onHomePressed: () {},
              onCalendarPressed: () {},
              onAiPressed: () {},
            );
          },
        ),
      ),
    );

    final homeIndicator = find.byKey(const Key('shell-tab-home-attention'));
    final calendarIndicator = find.byKey(
      const Key('shell-tab-calendar-attention'),
    );
    final aiIndicator = find.byKey(const Key('shell-tab-ai-attention'));
    final initialHomeElement = homeIndicator.evaluate().single;
    final initialCalendarElement = calendarIndicator.evaluate().single;
    final initialAiElement = aiIndicator.evaluate().single;

    expect(
      tester
          .widget<Badge>(
            find.descendant(of: homeIndicator, matching: find.byType(Badge)),
          )
          .isLabelVisible,
      isFalse,
    );

    updateBottomBar(() {
      showHomeAttention = true;
      showAiAttention = true;
    });
    await tester.pump();

    expect(homeIndicator.evaluate().single, same(initialHomeElement));
    expect(calendarIndicator.evaluate().single, same(initialCalendarElement));
    expect(aiIndicator.evaluate().single, same(initialAiElement));
    expect(
      tester
          .widget<Badge>(
            find.descendant(of: homeIndicator, matching: find.byType(Badge)),
          )
          .isLabelVisible,
      isTrue,
    );
    expect(
      tester
          .widget<Badge>(
            find.descendant(of: aiIndicator, matching: find.byType(Badge)),
          )
          .isLabelVisible,
      isTrue,
    );

    updateBottomBar(() {
      showHomeAttention = false;
      showAiAttention = false;
    });
    await tester.pump();

    expect(homeIndicator.evaluate().single, same(initialHomeElement));
    expect(aiIndicator.evaluate().single, same(initialAiElement));
    expect(tester.takeException(), isNull);
  });
}
