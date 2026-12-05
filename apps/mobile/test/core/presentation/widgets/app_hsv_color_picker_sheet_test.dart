import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_hsv_color_picker_sheet.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(800, 360),
  ]) {
    testWidgets('색상 선택창은 $size 에서 공통 어두운 재질과 한 줄 조작부를 사용한다', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _open(tester);
      final surface = tester.widget<AppGlassSurface>(
        find.byType(AppGlassSurface),
      );
      expect(surface.brightness, Brightness.dark);
      expect(find.byType(AppGlassSurface), findsOneWidget);
      expect(find.byType(LiquidGlassLayer), findsOneWidget);
      expect(find.text('배경 색상'), findsNothing);
      expect(find.text('#FFFFFF'), findsNothing);
      expect(find.text('취소'), findsNothing);
      expect(find.text('적용'), findsNothing);
      final cancel = find.byKey(const ValueKey('app-hsv-color-picker-cancel'));
      final apply = find.byKey(const ValueKey('app-hsv-color-picker-apply'));
      final scroll = find.byKey(const ValueKey('app-hsv-color-picker-sheet'));
      final topControls = tester.getRect(cancel);
      final preview = tester.getRect(
        find.byKey(const ValueKey('app-hsv-color-picker-preview')),
      );
      expect(tester.getRect(apply).center.dy, topControls.center.dy);
      expect(preview.center.dy, topControls.center.dy);
      for (final button in [cancel, apply]) {
        expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        expect(tester.widget<IconButton>(button).color, Colors.white);
        expect(
          tester.getRect(button).top,
          greaterThanOrEqualTo(tester.getRect(scroll).top),
        );
      }
      expect(
        tester
            .getSize(find.byKey(const ValueKey('app-hsv-color-picker-hue')))
            .height,
        48,
      );
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final cancelViaBarrier in [false, true]) {
    testWidgets('색상 변경 후 취소는 값을 적용하지 않는다: 바깥 터치 $cancelViaBarrier', (
      tester,
    ) async {
      var completed = false;
      Color? result = Colors.white;
      await _open(
        tester,
        onResult: (color) {
          result = color;
          completed = true;
        },
      );
      final field = tester.getRect(
        find.byKey(const ValueKey('app-hsv-color-picker-field')),
      );
      await tester.tapAt(field.center);
      await tester.pump();
      if (cancelViaBarrier) {
        await tester.tapAt(const Offset(1, 1));
      } else {
        await tester.tap(
          find.byKey(const ValueKey('app-hsv-color-picker-cancel')),
        );
      }
      await tester.pumpAndSettle();
      expect(completed, isTrue);
      expect(result, isNull);
    });
  }

  testWidgets('처음 고른 프레임 색상은 조작 없이도 그대로 적용한다', (tester) async {
    Color? result;
    const initial = Color(0xFF123456);
    await _open(tester, initial: initial, onResult: (color) => result = color);
    await tester.tap(find.byKey(const ValueKey('app-hsv-color-picker-apply')));
    await tester.pumpAndSettle();
    expect(result, initial);
  });

  testWidgets('HSV 선택기는 전체 색상에서 고른 값을 적용한다', (tester) async {
    Color? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await showAppHsvColorPickerSheet(
                context: context,
                initialColor: Colors.white,
              );
            },
            child: const Text('열기'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-hsv-color-picker-sheet')),
      findsOneWidget,
    );

    final hueRect = tester.getRect(
      find.byKey(const ValueKey('app-hsv-color-picker-hue')),
    );
    await tester.tapAt(hueRect.centerRight - const Offset(2, 0));
    await tester.pump();
    final fieldRect = tester.getRect(
      find.byKey(const ValueKey('app-hsv-color-picker-field')),
    );
    await tester.dragFrom(
      fieldRect.center,
      Offset(fieldRect.width * 0.2, -fieldRect.height * 0.2),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('app-hsv-color-picker-apply')));
    await tester.pumpAndSettle();

    expect(selected, isNotNull);
    expect(selected, isNot(Colors.white));
  });
}

Future<void> _open(
  WidgetTester tester, {
  Color initial = Colors.white,
  ValueChanged<Color?>? onResult,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await showAppHsvColorPickerSheet(
                context: context,
                initialColor: initial,
              );
              onResult?.call(result);
            },
            child: const Text('열기'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
}
