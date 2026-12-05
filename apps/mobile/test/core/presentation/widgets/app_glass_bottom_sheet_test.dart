import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_bottom_sheet.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';

void main() {
  testWidgets('높이 제한을 지정해도 태블릿 시트 폭은 동일하다', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final widths = <double>[];
    for (final constraints in [null, const BoxConstraints(maxHeight: 500)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAppGlassBottomSheet<void>(
                  context: context,
                  constraints: constraints,
                  builder: (_) =>
                      const SizedBox(width: double.infinity, height: 120),
                ),
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      widths.add(tester.getSize(find.byType(AppGlassSurface)).width);
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
    }
    expect(widths[1], widths[0]);
  });
  for (final brightness in Brightness.values) {
    testWidgets('$brightness 시트는 재질과 내부 테마 밝기를 함께 맞춘다', (tester) async {
      Brightness? contentBrightness;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAppGlassBottomSheet<void>(
                  context: context,
                  brightness: brightness,
                  builder: (context) {
                    contentBrightness = Theme.of(context).brightness;
                    return const SizedBox(height: 120);
                  },
                ),
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<AppGlassSurface>(find.byType(AppGlassSurface)).brightness,
        brightness,
      );
      expect(contentBrightness, brightness);
      expect(find.byType(LiquidGlassLayer), findsOneWidget);
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('열기'))).brightness,
        Brightness.light,
      );
    });
  }

  testWidgets('floating sheet keeps all edges inset and returns selection', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showAppGlassBottomSheet<int>(
                  context: context,
                  builder: (context) => SizedBox(
                    height: 160,
                    child: Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(7),
                        child: const Text('선택'),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(AppGlassSurface));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    expect(rect.left, greaterThanOrEqualTo(12));
    expect(screen.width - rect.right, greaterThanOrEqualTo(12));
    expect(screen.height - rect.bottom, greaterThanOrEqualTo(12));
    expect(find.byType(LiquidGlassLayer), findsOneWidget);
    await tester.tap(find.text('선택'));
    await tester.pumpAndSettle();
    expect(selected, 7);
  });

  testWidgets('keyboard inset moves the whole sheet without double padding', (
    tester,
  ) async {
    double? innerInset;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(viewInsets: const EdgeInsets.only(bottom: 200)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAppGlassBottomSheet<void>(
                context: context,
                builder: (context) {
                  innerInset = MediaQuery.viewInsetsOf(context).bottom;
                  return const SizedBox(height: 120, child: Text('내용'));
                },
              ),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(AppGlassSurface));
    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(rect.bottom, lessThanOrEqualTo(height - 212));
    expect(innerInset, 0);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.byType(AppGlassSurface), findsNothing);
  });
}
