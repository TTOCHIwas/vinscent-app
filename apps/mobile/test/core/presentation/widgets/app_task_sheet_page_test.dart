// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/navigation/app_task_sheet_page.dart';

void main() {
  Future<void> openSheet(WidgetTester tester, {bool canPop = true}) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (_) => CupertinoPageRoute<void>(
              builder: (context) => Scaffold(
                key: const Key('parent-page'),
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  AppTaskSheetRoute<void>(
                    child: PopScope(
                      canPop: canPop,
                      child: const SizedBox.expand(
                        key: Key('task-content'),
                        child: Text('일정 작성'),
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
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  testWidgets('작성 시트가 상단 공간을 남기고 부모 화면을 뒤에 유지한다', (tester) async {
    await openSheet(tester);
    final sheet = tester.getRect(find.byKey(const Key('task-content')));
    expect(sheet.top, greaterThan(0));
    expect(sheet.bottom, closeTo(800, 1));
    expect(tester.getRect(find.byKey(const Key('parent-page'))).width, lessThan(400));
    expect(find.text('열기'), findsOneWidget);
    Navigator.of(tester.element(find.text('일정 작성'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('일정 작성'), findsNothing);
    expect(find.text('열기'), findsOneWidget);
  });

  testWidgets('짧은 닫기 드래그는 복원되고 긴 드래그는 닫힌다', (tester) async {
    await openSheet(tester);
    final origin =
        tester.getTopLeft(find.byKey(const Key('task-content'))) +
        const Offset(100, 20);
    final gesture = await tester.startGesture(origin);
    await gesture.moveBy(const Offset(0, 65));
    await tester.pump(const Duration(milliseconds: 150));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('일정 작성'), findsOneWidget);
    await tester.dragFrom(origin, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('일정 작성'), findsNothing);
  });

  testWidgets('저장 보호가 걸린 시트는 드래그로 제거되지 않는다', (tester) async {
    await openSheet(tester, canPop: false);
    final origin =
        tester.getTopLeft(find.byKey(const Key('task-content'))) +
        const Offset(100, 20);
    await tester.dragFrom(origin, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('일정 작성'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
