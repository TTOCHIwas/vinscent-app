// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/home/presentation/widgets/home_foreground_portal.dart';

void main() {
  testWidgets('스크롤로 숨겨진 전경 버튼은 헤더를 덮거나 터치를 가로채지 않는다', (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var headerTaps = 0;
    var portalTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              GestureDetector(
                onTap: () => headerTaps++,
                child: const SizedBox(
                  height: 80,
                  width: double.infinity,
                  child: ColoredBox(color: Colors.white),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scroll,
                  child: Column(
                    children: [
                      const SizedBox(height: 100),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: HomeForegroundPortal(
                          portalKey: const Key('portal'),
                          placeholder: const SizedBox.square(dimension: 48),
                          child: GestureDetector(
                            key: const Key('portal-button'),
                            onTap: () => portalTaps++,
                            child: const SizedBox.square(
                              dimension: 48,
                              child: ColoredBox(color: Colors.red),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 1000),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('portal-button'));
    expect(button.hitTestable(), findsOneWidget);
    scroll.jumpTo(140);
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsNothing);
    await tester.tapAt(const Offset(24, 60));
    expect(headerTaps, 1);
    expect(portalTaps, 0);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(button);
    expect(portalTaps, 1);
    expect(tester.takeException(), isNull);
  });
}
