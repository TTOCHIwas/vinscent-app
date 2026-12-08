import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_page_header.dart';
import 'package:vinscent/core/theme/app_text_styles.dart';
import 'package:vinscent/features/questions/presentation/widgets/question_detail_header.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';
import 'package:vinscent/features/shell/presentation/widgets/shell_floating_dock_scope.dart';

void main() {
  for (final hinge in [
    const Rect.fromLTWH(600, 0, 24, 790),
    const Rect.fromLTWH(1150, 0, 64, 790),
  ]) {
    testWidgets('back follows the dock safe axis around hinge $hinge', (
      tester,
    ) async {
      _viewport(tester, const Size(1240, 790));
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.fromLTRB(30, 24, 20, 28),
                displayFeatures: [
                  ui.DisplayFeature(
                    bounds: hinge,
                    type: ui.DisplayFeatureType.hinge,
                    state: ui.DisplayFeatureState.postureHalfOpened,
                  ),
                ],
              ),
              child: child!,
            ),
            home: AppShell(
              location: '/ai/focused',
              child: Align(
                alignment: Alignment.topCenter,
                child: AppPageHeader(title: '집중 질문', onBackPressed: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final back = tester.getRect(find.byTooltip('뒤로가기'));
      final dock = tester.getRect(find.byKey(const Key('shell-floating-dock')));
      expect(back.overlaps(hinge), isFalse);
      expect(back.center.dx, dock.center.dx);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shell-floating-dock')), findsNothing);
      expect(tester.getCenter(find.byTooltip('뒤로가기')).dx, back.center.dx);
      expect(
        tester.getRect(find.byTooltip('뒤로가기')).bottom,
        lessThanOrEqualTo(470),
      );
      expect(find.byTooltip('뒤로가기').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('landscape title starts left and back aligns above the dock', (
    tester,
  ) async {
    _viewport(tester, const Size(1240, 790));
    var backs = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AppShell(
            location: '/ai/focused',
            child: Column(
              children: [
                AppPageHeader(title: '집중 질문', onBackPressed: () => backs++),
                const Expanded(child: SizedBox()),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('집중 질문');
    final back = find.byTooltip('뒤로가기');
    final dock = tester.getRect(find.byKey(const Key('shell-floating-dock')));
    expect(tester.getRect(title).left, 20);
    expect(tester.widget<Text>(title).style, AppTextStyles.pageTitle);
    expect(tester.getCenter(back).dx, dock.center.dx);
    expect(dock.top - tester.getRect(back).bottom, 12);
    await tester.tap(back);
    expect(backs, 1);
  });

  testWidgets('portrait keeps centered title and left back', (tester) async {
    _viewport(tester, const Size(400, 800));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppPageHeader(title: '지난 질문', onBackPressed: () {}),
        ),
      ),
    );
    expect(tester.getCenter(find.text('지난 질문')).dx, 200);
    expect(tester.getCenter(find.byTooltip('뒤로가기')).dx, 44);
    expect(
      tester.widget<Text>(find.text('지난 질문')).style,
      AppTextStyles.shellTitle,
    );
  });

  testWidgets('back stays usable with hidden tabs and an open keyboard', (
    tester,
  ) async {
    _viewport(tester, const Size(740, 400));
    addTearDown(tester.view.resetViewInsets);
    var backs = 0;
    var actions = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AppShell(
            location: '/ai/memories',
            child: Column(
              children: [
                AppPageHeader(
                  title: '기억한 내용',
                  onBackPressed: () => backs++,
                  action: IconButton(
                    tooltip: '추가 동작',
                    onPressed: () => actions++,
                    icon: const Icon(Icons.add),
                  ),
                ),
                const Expanded(child: SizedBox()),
              ],
            ),
          ),
        ),
      ),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shell-floating-dock')), findsNothing);
    final back = find.byTooltip('뒤로가기').hitTestable();
    expect(back, findsOneWidget);
    expect(
      tester.getCenter(back).dx,
      740 - ShellFloatingDockLayout.margin - 36,
    );
    await tester.tap(back);
    await tester.tap(find.byTooltip('추가 동작'));
    expect(backs, 1);
    expect(actions, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'question detail shares landscape alignment and keeps its action',
    (tester) async {
      _viewport(tester, const Size(800, 600));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuestionDetailHeader(
              assignedDate: DateTime(2026, 12, 8),
              onBackPressed: () {},
              action: const Icon(Icons.info_outline),
            ),
          ),
        ),
      );
      expect(tester.getRect(find.text('12월 08일')).left, 20);
      expect(tester.getCenter(find.byTooltip('뒤로가기')).dx, 752);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    },
  );

  testWidgets('short landscape keeps back and tabs in separate hit regions', (
    tester,
  ) async {
    _viewport(tester, const Size(740, 180));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AppShell(
            location: '/ai/focused',
            child: Align(
              alignment: Alignment.topCenter,
              child: AppPageHeader(title: '집중 질문', onBackPressed: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final back = tester.getRect(find.byTooltip('뒤로가기'));
    final dock = tester.getRect(find.byKey(const Key('shell-floating-dock')));
    expect(back.overlaps(dock), isFalse);
    expect(back.bottom, lessThan(dock.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('functional editor can retain its existing control layout', (
    tester,
  ) async {
    _viewport(tester, const Size(740, 400));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppPageHeader(
            title: '',
            adaptToLandscape: false,
            onBackPressed: () {},
          ),
        ),
      ),
    );
    expect(tester.getCenter(find.byTooltip('뒤로가기')).dx, 44);
  });
}

void _viewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}
