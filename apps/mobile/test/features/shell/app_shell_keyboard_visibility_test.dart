// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_keyboard_accessory.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';

void main() {
  testWidgets('셸은 Scaffold가 제거한 키보드 가림 상태를 본문에 전달한다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    bool? visible;
    double? inset;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: AppShell(
            location: '/monthly',
            child: Builder(
              builder: (context) {
                visible = AppKeyboardVisibility.of(context);
                inset = MediaQuery.viewInsetsOf(context).bottom;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(visible, isFalse);
    final dock = tester.element(find.byType(AppBottomBar));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(inset, 0);
    expect(visible, isTrue);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(dock.mounted, isTrue);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(visible, isFalse);
    expect(tester.element(find.byType(AppBottomBar)), same(dock));
    expect(tester.takeException(), isNull);
  });
}
