// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_confirmation_dialog.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_alert_dialog.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_bottom_sheet.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_live_modal_glass.dart';
import 'package:vinscent/core/presentation/widgets/app_modal_backdrop.dart';
import 'package:vinscent/core/presentation/widgets/app_modal_glass_filter.dart';

void main() {
  for (final destructive in [false, true]) {
    testWidgets('확인창 배경막은 위험도에 따라 달라지고 바깥 터치를 차단한다 $destructive', (
      tester,
    ) async {
      var opened = 0;
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  opened++;
                  result = await showAppConfirmationDialog(
                    context: context,
                    title: '계속할까요?',
                    confirmLabel: '확인',
                    isDestructive: destructive,
                  );
                },
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      final outside = tester.getCenter(find.text('열기'));
      await tester.tapAt(outside);
      await tester.pumpAndSettle();
      final route = ModalRoute.of(
        tester.element(find.byType(AppModalGlassSurface)),
      )!;
      expect(
        route.barrierColor,
        Color.fromRGBO(0, 0, 0, destructive ? 0.30 : 0.25),
      );
      await tester.tapAt(outside);
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(result, isFalse);
      expect(find.byType(AppModalGlassSurface), findsNothing);
    });
  }

  for (final viewport in [const Size(412, 891), const Size(891, 412)]) {
    test('화면 밖으로 드래그해도 표시 영역을 포함하고 버퍼 크기를 유지한다 $viewport', () {
      const ratio = 2.625;
      final screen = Offset.zero & viewport;
      final initial = Rect.fromLTWH(
        12,
        viewport.height - 250,
        viewport.width - 24,
        238,
      );
      final resting = liveModalPass(initial, viewport, ratio);
      for (final dy in [0.0, 12.2, 59.65, 126.5, 249.0]) {
        final sheet = initial.shift(Offset(0, dy));
        final pass = liveModalPass(sheet, viewport, ratio);
        expect(pass.width, closeTo(resting.width, 0.001));
        expect(pass.height, closeTo(resting.height, 0.001));
        expect(pass.top * ratio, closeTo((pass.top * ratio).round(), 0.001));
        expect(pass.bottom, lessThanOrEqualTo(viewport.height + 0.001));
        final visible = sheet.intersect(screen);
        expect(pass.top, lessThanOrEqualTo(visible.top));
        expect(pass.left, lessThanOrEqualTo(visible.left));
        expect(pass.right, greaterThanOrEqualTo(visible.right));
        expect(pass.bottom, greaterThanOrEqualTo(visible.bottom - 1 / ratio));
      }
    });
  }

  for (final highContrast in [false, true]) {
    testWidgets('실시간 모달은 고대비 설정과 닫기 결과를 유지한다 $highContrast', (tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(highContrast: highContrast),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showAppGlassDialog<bool>(
                    context: context,
                    builder: (context) => AppGlassAlertDialog(
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('완료'),
                        ),
                      ],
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
      if (highContrast) {
        expect(find.byType(AppLiveModalGlass), findsNothing);
        expect(find.byType(AppGlassSurface), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      } else {
        expectLiveSurface(tester);
      }
      await tester.tap(find.text('완료'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(find.byType(AppModalGlassSurface), findsNothing);
    });
  }

  testWidgets('시트에서 확인 모달로 이어져도 두 전환을 완료한다', (tester) async {
    await tester.runAsync(AppModalGlassSurface.precache);
    bool? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final selected = await showAppGlassBottomSheet<bool>(
                  context: context,
                  builder: (context) => SizedBox(
                    height: 180,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('다음'),
                    ),
                  ),
                );
                if (selected != true || !context.mounted) return;
                confirmed = await showAppConfirmationDialog(
                  context: context,
                  title: '계속할까요?',
                  confirmLabel: '확인',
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
    await tester.tap(find.text('다음'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(AppModalGlassSurface), findsOneWidget);
    expect(find.text('다음'), findsNothing);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('일반 시트도 드래그 중 실시간 글래스와 닫기 동작을 유지한다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppGlassBottomSheet<void>(
              context: context,
              builder: (_) =>
                  const SizedBox(height: 240, child: Center(child: Text('시트'))),
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    final start = tester.getCenter(find.text('시트'));
    expect(
      ModalRoute.of(tester.element(find.text('시트')))?.barrierColor,
      const Color.fromRGBO(0, 0, 0, 0.15),
    );
    final drag = await tester.startGesture(start);
    await drag.moveBy(const Offset(0, 30));
    await tester.pump();
    await drag.moveBy(const Offset(0, 50));
    await tester.pump();
    expect(tester.getCenter(find.text('시트')).dy, greaterThan(start.dy));
    expectLiveSurface(tester);
    await drag.moveBy(const Offset(0, 180));
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.byType(AppModalGlassSurface), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final isSheet in [true, false]) {
    testWidgets('공통 모달 배경이 첫 프레임부터 열림과 닫힘을 그린다 $isSheet', (tester) async {
      await tester.runAsync(AppModalGlassSurface.precache);
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = isSheet
                      ? await showAppGlassBottomSheet<bool>(
                          context: context,
                          builder: (context) => SizedBox(
                            height: 180,
                            child: TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('선택'),
                            ),
                          ),
                        )
                      : await showAppConfirmationDialog(
                          context: context,
                          title: '변경할까요?',
                          confirmLabel: '선택',
                        );
                },
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.byType(AppModalGlassSurface), findsOneWidget);
      expectLiveSurface(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('선택'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 35));
      expect(find.byType(AppModalGlassSurface), findsOneWidget);
      expectLiveSurface(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AppModalGlassSurface), findsNothing);
      expect(result, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}

void expectLiveSurface(WidgetTester tester) {
  final glass = find.byType(AppGlassSurface);
  if (AppModalGlassFilter.isReady) {
    expect(find.byType(AppLiveModalGlass), findsOneWidget);
    return;
  }
  expect(tester.widget<AppGlassSurface>(glass).useNativeBackdrop, isTrue);
}
