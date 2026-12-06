// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_swipe_dismiss_surface.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    VoidCallback onDismissed, {
    bool animate = true,
  }) => tester.pumpWidget(
    MaterialApp(
      home: StoryCardSwipeDismissSurface(
        animateDismissal: animate,
        onDismissed: onDismissed,
        child: const ColoredBox(color: Colors.white),
      ),
    ),
  );
  testWidgets('카드 닫기 드래그 취소는 임계점 이후에도 복원한다', (tester) async {
    var dismissed = false;
    await show(tester, () => dismissed = true);
    final gesture = await tester.startGesture(const Offset(200, 150));
    await gesture.moveBy(const Offset(0, 240));
    await tester.pump();
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(dismissed, isFalse);
    final transform = tester.widget<Transform>(
      find.byKey(const Key('story-card-stack-dismiss-translation')),
    );
    expect(transform.transform.storage[13], 0);
  });
  testWidgets('원래 카드로 복귀할 때 별도 화면 이탈 애니메이션을 기다리지 않는다', (tester) async {
    var dismissed = false;
    await show(tester, () => dismissed = true, animate: false);
    await tester.dragFrom(const Offset(200, 150), const Offset(0, 240));
    expect(dismissed, isTrue);
  });
}
