// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_week_alignment.dart';

void main() {
  testWidgets('선택 주 이동은 이어지고 접기 진행률은 손가락 위치를 즉시 따른다', (tester) async {
    Future<void> show(double row, double collapse) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: CalendarWeekAlignment(
            row: row,
            rowPitch: 60,
            collapseProgress: collapse,
            reducedMotion: false,
            child: const SizedBox(key: Key('grid'), width: 100, height: 100),
          ),
        ),
      ),
    );
    await show(0, 1);
    final origin = tester.getTopLeft(find.byKey(const Key('grid'))).dy;
    await show(2, 1);
    await tester.pump(const Duration(milliseconds: 100));
    final moved = tester.getTopLeft(find.byKey(const Key('grid'))).dy - origin;
    expect(moved, lessThan(0));
    expect(moved, greaterThan(-120));
    await show(2, 0.5);
    expect(
      tester.getTopLeft(find.byKey(const Key('grid'))).dy - origin,
      closeTo(moved / 2, 0.5),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('grid'))).dy - origin,
      closeTo(-60, 0.5),
    );
  });
}
