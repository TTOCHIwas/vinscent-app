// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/navigation/app_shared_element.dart';

void main() {
  testWidgets('선택한 위치에서 확대하고 닫으면 같은 목록 상태로 돌아온다', (tester) async {
    final tag = Object();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            key: const Key('source-page'),
            body: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: AppSharedElement(
                  tag: tag,
                  rotation: -0.2,
                  child: SizedBox(
                    key: const Key('source-card'),
                    width: 80,
                    height: 100,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        AppSharedElementRoute<void>(
                          reducedMotion: false,
                          barrierLabel: '닫기',
                          builder: (_) => Scaffold(
                            body: Center(
                              child: AppSharedElement(
                                tag: tag,
                                child: SizedBox(
                                  width: 280,
                                  height: 350,
                                  child: TextButton(
                                    onPressed: () =>
                                        Navigator.of(context).pop(),
                                    child: const Text('닫기'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      child: const Text('열기'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final source = tester.element(find.byKey(const Key('source-page')));
    await tester.tap(find.text('열기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(Hero), findsNWidgets(2));
    final flyingWidth = tester
        .getSize(find.byKey(const Key('source-card')))
        .width;
    expect(flyingWidth, greaterThan(80));
    expect(flyingWidth, lessThan(280));
    final flightTransform = tester.widget<Transform>(
      find
          .ancestor(
            of: find.byKey(const Key('source-card')),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(flightTransform.transform.storage[1], greaterThan(-0.2));
    expect(flightTransform.transform.storage[1], lessThan(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
    expect(tester.element(find.byKey(const Key('source-page'))), same(source));
    final restored = tester.widget<Transform>(
      find
          .ancestor(
            of: find.byKey(const Key('source-card')),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(restored.transform.storage[1], closeTo(-0.198669, 0.0001));
    expect(tester.takeException(), isNull);
  });
}
