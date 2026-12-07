// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/layout/app_landscape_list_detail.dart';

void main() {
  testWidgets(
    'selection persists through portrait and both panes supply Material',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1240, 790);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: AppLandscapeListDetail(
            entries: const [
              AppLandscapeEntry(
                id: 'a',
                title: '첫 항목',
                detail: Center(child: Text('첫 상세')),
              ),
              AppLandscapeEntry(
                id: 'b',
                title: '둘째 항목',
                detail: Center(child: ListTile(title: Text('둘째 상세'))),
              ),
            ],
            fallback: const Center(child: Text('세로 목록')),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('landscape-entry-b')));
      await tester.pumpAndSettle();
      expect(find.text('둘째 상세'), findsOneWidget);
      tester.view.physicalSize = const Size(790, 1240);
      await tester.pumpAndSettle();
      expect(find.text('세로 목록'), findsOneWidget);
      tester.view.physicalSize = const Size(1240, 790);
      await tester.pumpAndSettle();
      expect(find.text('둘째 상세'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
