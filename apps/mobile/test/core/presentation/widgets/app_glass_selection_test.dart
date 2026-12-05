import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_control_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_selection.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';

final _indicator = find.byKey(const ValueKey('app-glass-selection-indicator'));

void main() {
  testWidgets('단색 바탕 위에서 선택 항목 하나만 공통 글래스로 표시한다', (tester) async {
    await tester.pumpWidget(const _SelectionHarness());
    await tester.pumpAndSettle();
    expect(find.byType(AppControlSurface), findsOneWidget);
    expect(find.byType(AppGlassSurface), findsOneWidget);
    expect(
      tester.widget<AppGlassSurface>(_indicator).brightness,
      Brightness.dark,
    );
    final bar = tester.getRect(find.byType(AppControlSurface));
    final glass = tester.getRect(find.byType(LiquidGlassLayer));
    expect(glass, tester.getRect(_indicator));
    expect(glass.width, lessThan(bar.width / 2));
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(AppControlSurface),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, const Color(0x99191919));
    expect(material.elevation, 0);
  });

  testWidgets('선택하지 않은 도구 모음도 안전하게 해제한다', (tester) async {
    await tester.pumpWidget(const _SelectionHarness(initialIndex: null));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('선택이 없으면 글래스를 숨기고 첫 선택 위치에 표시한다', (tester) async {
    final key = GlobalKey<_SelectionHarnessState>();
    await tester.pumpWidget(_SelectionHarness(key: key, initialIndex: null));
    expect(_indicator, findsNothing);
    expect(find.byType(LiquidGlassLayer), findsNothing);
    final last = tester.getRect(
      find.widgetWithText(AppGlassSelectionButton, '옵션 2'),
    );
    key.currentState!.select(2);
    await tester.pumpAndSettle();
    expect(tester.getRect(_indicator), last);
    key.currentState!.select(0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    key.currentState!.select(null);
    await tester.pump();
    expect(_indicator, findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  for (final axis in Axis.values) {
    for (final direction in TextDirection.values) {
      testWidgets('$axis $direction 항목 간격을 포함해 글래스 위치와 크기를 맞춘다', (
        tester,
      ) async {
        final key = GlobalKey<_SelectionHarnessState>();
        await tester.pumpWidget(
          _SelectionHarness(
            key: key,
            axis: axis,
            textDirection: direction,
            spacing: 6,
          ),
        );
        expect(
          tester.getRect(_indicator),
          tester.getRect(find.widgetWithText(AppGlassSelectionButton, '옵션 0')),
        );
        key.currentState!.select(2);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(_indicator),
          tester.getRect(find.widgetWithText(AppGlassSelectionButton, '옵션 2')),
        );
      });
    }
  }

  testWidgets('선택 표시는 크기를 유지하며 이동하고 작은 탄성으로 멈춘다', (tester) async {
    final key = GlobalKey<_SelectionHarnessState>();
    await tester.pumpWidget(_SelectionHarness(key: key));
    final start = tester.getRect(_indicator);

    key.currentState!.select(1);
    await tester.pump();
    expect(tester.getRect(_indicator), start);
    await tester.pump(const Duration(milliseconds: 60));
    final middle = tester.getRect(_indicator);
    expect(middle.left, greaterThan(start.left));
    expect(middle.left, lessThan(start.left + 100));
    expect(middle.size, start.size);

    var furthest = middle.left;
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final rect = tester.getRect(_indicator);
      expect(rect.size, start.size);
      if (rect.left > furthest) furthest = rect.left;
    }
    expect(furthest, greaterThan(start.left + 100));
    expect(furthest, lessThan(start.left + 103));
    await tester.pumpAndSettle();
    expect(tester.getRect(_indicator), start.translate(100, 0));
    expect(_indicator, findsOneWidget);
  });

  testWidgets('연속 선택 시 현재 위치에서 이어서 이동한다', (tester) async {
    final key = GlobalKey<_SelectionHarnessState>();
    await tester.pumpWidget(_SelectionHarness(key: key));
    final start = tester.getRect(_indicator);
    key.currentState!.select(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final interrupted = tester.getRect(_indicator);

    key.currentState!.select(1);
    await tester.pump();
    expect(tester.getRect(_indicator), interrupted);
    await tester.pumpAndSettle();
    expect(tester.getRect(_indicator), start.translate(100, 0));
  });

  for (final axis in Axis.values) {
    testWidgets('$axis 방향에 맞춰 선택 표시를 이동한다', (tester) async {
      final key = GlobalKey<_SelectionHarnessState>();
      await tester.pumpWidget(_SelectionHarness(key: key, axis: axis));
      final start = tester.getRect(_indicator);
      key.currentState!.select(1);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(_indicator),
        start.translate(
          axis == Axis.horizontal ? 100 : 0,
          axis == Axis.vertical ? 100 : 0,
        ),
      );
    });
  }

  testWidgets('오른쪽에서 왼쪽으로 읽는 환경에서는 이동 방향도 바뀐다', (tester) async {
    final key = GlobalKey<_SelectionHarnessState>();
    await tester.pumpWidget(
      _SelectionHarness(key: key, textDirection: TextDirection.rtl),
    );
    final start = tester.getRect(_indicator);
    key.currentState!.select(1);
    await tester.pumpAndSettle();
    expect(tester.getRect(_indicator), start.translate(-100, 0));
  });

  testWidgets('동작 줄이기는 진행 중인 이동도 즉시 완료한다', (tester) async {
    final key = GlobalKey<_SelectionHarnessState>();
    await tester.pumpWidget(_SelectionHarness(key: key));
    final start = tester.getRect(_indicator);
    key.currentState!.select(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    key.currentState!.reduceMotion();
    await tester.pump();
    expect(tester.getRect(_indicator), start.translate(200, 0));
    expect(tester.hasRunningAnimations, isFalse);

    key.currentState!.select(1);
    await tester.pump();
    expect(tester.getRect(_indicator), start.translate(100, 0));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('터치 파동 없이 선택 의미와 비활성 동작을 유지한다', (tester) async {
    final semantics = tester.ensureSemantics();
    final key = GlobalKey<_SelectionHarnessState>();
    await tester.pumpWidget(_SelectionHarness(key: key));
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('옵션 0'))
          .flagsCollection
          .isSelected,
      ui.Tristate.isTrue,
    );
    await tester.tap(find.text('옵션 1'));
    await tester.pumpAndSettle();
    expect(key.currentState!.index, 1);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('옵션 1'))
          .flagsCollection
          .isSelected,
      ui.Tristate.isTrue,
    );
    await tester.tap(find.text('옵션 2'));
    expect(key.currentState!.index, 1);
    for (final button in tester.widgetList<InkWell>(find.byType(InkWell))) {
      expect(button.splashFactory, NoSplash.splashFactory);
    }
    semantics.dispose();
  });
}

class _SelectionHarness extends StatefulWidget {
  const _SelectionHarness({
    super.key,
    this.axis = Axis.horizontal,
    this.textDirection = TextDirection.ltr,
    this.initialIndex = 0,
    this.spacing = 0,
  });

  final Axis axis;
  final TextDirection textDirection;
  final int? initialIndex;
  final double spacing;

  @override
  State<_SelectionHarness> createState() => _SelectionHarnessState();
}

class _SelectionHarnessState extends State<_SelectionHarness> {
  late int? index = widget.initialIndex;
  var _reduceMotion = false;

  void select(int? value) => setState(() => index = value);
  void reduceMotion() => setState(() => _reduceMotion = true);

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: _reduceMotion),
      child: Directionality(
        textDirection: widget.textDirection,
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: widget.axis == Axis.horizontal ? 308 : 68,
              height: widget.axis == Axis.horizontal ? 68 : 308,
              child: AppControlSurface(
                child: AppGlassSelection(
                  selectedIndex: index,
                  axis: widget.axis,
                  spacing: widget.spacing,
                  children: [
                    for (var item = 0; item < 3; item++)
                      AppGlassSelectionButton(
                        label: '옵션 $item',
                        selected: item == index,
                        onPressed: item == 2 ? null : () => select(item),
                        child: Center(child: Text('옵션 $item')),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
