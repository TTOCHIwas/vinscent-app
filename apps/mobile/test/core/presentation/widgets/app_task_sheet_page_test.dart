// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/navigation/app_task_sheet_page.dart';

void main() {
  final window = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .implicitView!;
  setUp(() {
    window.devicePixelRatio = 1;
    window.physicalSize = const Size(560, 600);
  });
  tearDown(() {
    window.resetPhysicalSize();
    window.resetDevicePixelRatio();
  });

  Future<void> openSheet(
    WidgetTester tester, {
    bool canPop = true,
    ValueNotifier<bool>? policy,
    bool scrollable = false,
    bool editable = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final popPolicy = policy ?? ValueNotifier(canPop);
    if (policy == null) addTearDown(popPolicy.dispose);
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (_) => CupertinoPageRoute<void>(
          builder: (context) => Scaffold(
            key: const Key('parent-page'),
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  AppTaskSheetRoute<void>(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: popPolicy,
                      builder: (context, allowed, child) =>
                          PopScope(canPop: allowed, child: child!),
                      child: SizedBox.expand(
                        key: const Key('task-content'),
                        child: scrollable
                            ? ListView(
                                primary: true,
                                children: const [
                                  SizedBox(height: 1600, child: Text('일정 작성')),
                                ],
                              )
                            : editable
                            ? Column(
                                children: const [
                                  Text('일정 작성'),
                                  TextField(key: Key('sheet-draft')),
                                ],
                              )
                            : const Text('일정 작성'),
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

  testWidgets(
    'task draft retains its editable state in the inset landscape sheet',
    (tester) async {
      await openSheet(tester, editable: true);
      final field = find.byKey(const Key('sheet-draft'));
      await tester.enterText(field, '회전해도 남을 일정 초안');
      final before = tester.state<EditableTextState>(find.byType(EditableText));
      tester.view.physicalSize = const Size(1240, 790);
      await tester.pumpAndSettle();
      final sheet = tester.getRect(find.byKey(const Key('task-content')));
      expect(sheet.width, lessThanOrEqualTo(600));
      expect(sheet.left, greaterThan(600));
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(before),
      );
      expect(
        tester.widget<TextField>(field).controller?.text ??
            tester
                .widget<EditableText>(find.byType(EditableText))
                .controller
                .text,
        '회전해도 남을 일정 초안',
      );
      tester.view.physicalSize = const Size(400, 800);
      await tester.pumpAndSettle();
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(before),
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('작성 시트가 상단 공간을 남기고 부모 화면을 뒤에 유지한다', (tester) async {
    await openSheet(tester);
    final sheet = tester.getRect(find.byKey(const Key('task-content')));
    expect(sheet.top, greaterThan(0));
    expect(sheet.bottom, closeTo(800, 1));
    expect(
      tester.getRect(find.byKey(const Key('parent-page'))).width,
      lessThan(400),
    );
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

  testWidgets('본문 스크롤의 닫기 드래그가 취소되면 시트를 복원한다', (tester) async {
    await openSheet(tester, scrollable: true);
    final initial = tester.getRect(find.byKey(const Key('task-content')));
    final gesture = await tester.startGesture(
      initial.topLeft + const Offset(100, 120),
    );
    await gesture.moveBy(Offset(0, initial.height * 0.4));
    await tester.pump();
    expect(
      tester.getTopLeft(find.byKey(const Key('task-content'))).dy,
      greaterThan(initial.top + 100),
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(find.text('일정 작성'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('task-content'))).dy,
      closeTo(initial.top, 1),
    );
  });

  testWidgets('헤더 드래그가 취소되면 닫기 임계점을 지나도 시트를 복원한다', (tester) async {
    await openSheet(tester);
    final initial = tester.getRect(find.byKey(const Key('task-content')));
    final gesture = await tester.startGesture(
      initial.topLeft + const Offset(100, 20),
    );
    await gesture.moveBy(Offset(0, initial.height * 0.4));
    await tester.pump();
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(find.text('일정 작성'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('task-content'))).dy,
      closeTo(initial.top, 1),
    );
  });

  testWidgets('시트가 열린 뒤 내용이 바뀌어도 닫기 보호가 즉시 적용된다', (tester) async {
    final policy = ValueNotifier(true);
    addTearDown(policy.dispose);
    await openSheet(tester, policy: policy);
    policy.value = false;
    await tester.pumpAndSettle();
    final origin =
        tester.getTopLeft(find.byKey(const Key('task-content'))) +
        const Offset(100, 20);
    await tester.dragFrom(origin, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('일정 작성'), findsOneWidget);
  });
}
