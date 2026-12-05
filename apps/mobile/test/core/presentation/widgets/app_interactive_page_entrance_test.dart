// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/navigation/app_interactive_page_entrance.dart';
import 'package:vinscent/core/presentation/navigation/app_left_page.dart';

void main() {
  testWidgets('좌측 화면은 오른쪽 가장자리에서 왼쪽으로 닫고 짧은 드래그는 복원한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  AppLeftPageRoute<void>(
                    builder: (_) => _Destination(onInitialize: () {}),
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
    final gesture = await tester.startGesture(const Offset(398, 400));
    await gesture.moveBy(const Offset(-60, 0));
    await tester.pump();
    expect(
      tester.getTopLeft(find.byKey(const Key('destination'))).dx,
      lessThan(0),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('destination'))).dx,
      closeTo(0, 1),
    );
    await tester.dragFrom(const Offset(398, 400), const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('destination')), findsNothing);
  });

  testWidgets('드래그 중 화면이 따라오고 경로 확정 시 같은 상태를 이어 쓴다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var initialized = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: AppInteractivePageEntrance(
              enabled: true,
              pageBuilder: (_) =>
                  _Destination(onInitialize: () => initialized++),
              onCommit: (entrance) => Navigator.of(context).push(
                AppLeftPageRoute<void>(
                  builder: (_) => entrance.child,
                  enteredInteractively: true,
                ),
              ),
              child: const SizedBox.expand(child: Text('홈')),
            ),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(80, 400));
    await gesture.moveBy(const Offset(140, 0));
    await tester.pump();
    final preview = tester.getRect(find.byKey(const Key('destination')));
    expect(preview.left, greaterThan(-400));
    expect(preview.left, lessThan(0));
    expect(initialized, 1);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('destination'))).dx,
      closeTo(0, 1),
    );
    expect(initialized, 1);
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('홈'), findsOneWidget);
    expect(find.byKey(const Key('destination')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('진입을 되돌리면 임시 화면과 경로를 남기지 않는다', (tester) async {
    var committed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppInteractivePageEntrance(
            enabled: true,
            pageBuilder: (_) =>
                const ColoredBox(key: Key('preview'), color: Colors.black),
            onCommit: (_) => committed = true,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(80, 300));
    await gesture.moveBy(const Offset(90, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-80, 0));
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(committed, isFalse);
    expect(find.byKey(const Key('preview')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('입력 취소는 진입 임계점을 지나도 카메라를 열지 않는다', (tester) async {
    var committed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppInteractivePageEntrance(
            enabled: true,
            pageBuilder: (_) => const SizedBox.expand(key: Key('preview')),
            onCommit: (_) => committed = true,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(80, 300));
    await gesture.moveBy(const Offset(220, 0));
    await tester.pump();
    expect(find.byKey(const Key('preview')), findsOneWidget);
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(committed, isFalse);
    expect(find.byKey(const Key('preview')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _Destination extends StatefulWidget {
  const _Destination({required this.onInitialize});
  final VoidCallback onInitialize;
  @override
  State<_Destination> createState() => _DestinationState();
}

class _DestinationState extends State<_Destination> {
  @override
  void initState() {
    super.initState();
    widget.onInitialize();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('destination'),
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('닫기'),
      ),
    ),
  );
}
