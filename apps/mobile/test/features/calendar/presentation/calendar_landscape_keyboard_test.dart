import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_detail_date_header.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';

import '../../../support/story_loop_fixtures.dart';
import 'calendar_screen_test_support.dart';

void main() {
  testWidgets(
    'horizontal hinge uses the same pane origin when keyboard reduces available height',
    (tester) async {
      _setViewport(tester, const Size(1264, 790));
      const hinge = Rect.fromLTWH(0, 210, 1264, 20);
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        displayFeatures: [
          const ui.DisplayFeature(
            bounds: hinge,
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureHalfOpened,
          ),
        ],
        withShell: true,
      );
      final input = find.byKey(const Key('calendar-quick-event-input'));
      await tester.enterText(input, '수평 경첩 초안');
      final edit = tester.state<EditableTextState>(find.byType(EditableText));
      for (final inset in [410.0, 320.0, 0.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        tester.view.padding = FakeViewPadding(
          top: 24,
          bottom: inset == 0 ? 24 : 0,
        );
        await tester.pumpAndSettle();
        expect(input.hitTestable(), findsOneWidget);
        expect(tester.getRect(input).overlaps(hinge), isFalse);
        expect(
          tester.state<EditableTextState>(find.byType(EditableText)),
          same(edit),
        );
        expect(find.text('수평 경첩 초안'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  for (final size in [
    const Size(1264, 790),
    const Size(800, 720),
    const Size(800, 600),
  ]) {
    testWidgets(
      'landscape keyboard preserves both panes and the active draft at $size',
      (tester) async {
        _setViewport(tester, size);
        final router = await pumpCalendar(
          tester,
          repository: FakeStoryLoopReadRepository(),
          initialDate: DateTime(2026, 5, 31),
          withShell: true,
        );
        final month = find.byKey(const Key('calendar-landscape-month'));
        final detail = find.byKey(const Key('calendar-landscape-detail'));
        final input = find.byKey(const Key('calendar-quick-event-input'));
        final beforeMonth = tester.getRect(month);
        final beforeDetail = tester.getRect(detail);
        final beforeUri = router.routeInformationProvider.value.uri;
        await tester.enterText(input, '오후 7시 함께 산책');
        final edit = tester.state<EditableTextState>(find.byType(EditableText));
        final controller = tester
            .widget<EditableText>(find.byType(EditableText))
            .controller;
        controller.selection = const TextSelection(
          baseOffset: 0,
          extentOffset: 2,
        );

        for (final inset in [
          200.0,
          320.0,
          if (size.height >= 720) 440.0,
          0.0,
        ]) {
          tester.view.viewInsets = FakeViewPadding(bottom: inset);
          tester.view.padding = FakeViewPadding(
            top: 24,
            bottom: inset == 0 ? 24 : 0,
          );
          await tester.pumpAndSettle();
          expect(month, findsOneWidget);
          expect(detail, findsOneWidget);
          expect(tester.getRect(month).left, beforeMonth.left);
          expect(tester.getRect(month).width, beforeMonth.width);
          expect(tester.getRect(detail).left, beforeDetail.left);
          expect(tester.getRect(detail).width, beforeDetail.width);
          expect(input.hitTestable(), findsOneWidget);
          expect(
            tester.getRect(input).bottom,
            lessThanOrEqualTo(size.height - inset),
          );
          expect(
            tester.state<EditableTextState>(find.byType(EditableText)),
            same(edit),
          );
          expect(controller.text, '오후 7시 함께 산책');
          expect(
            controller.selection,
            const TextSelection(baseOffset: 0, extentOffset: 2),
          );
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .focusNode
                .hasFocus,
            true,
          );
          expect(
            tester
                .widget<CalendarDetailDateHeader>(
                  find.descendant(
                    of: detail,
                    matching: find.byType(CalendarDetailDateHeader),
                  ),
                )
                .date,
            DateTime(2026, 5, 31),
          );
          expect(router.routeInformationProvider.value.uri, beforeUri);
          if (inset > 0) {
            expect(find.byType(AppBottomBar), findsNothing);
            final scrollable = find.descendant(
              of: month,
              matching: find.byType(Scrollable),
            );
            expect(
              tester
                  .state<ScrollableState>(scrollable)
                  .position
                  .maxScrollExtent,
              greaterThan(0),
            );
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets(
    'very tall keyboard keeps the input visible through a safe fallback and back',
    (tester) async {
      _setViewport(tester, const Size(800, 720));
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        withShell: true,
      );
      final input = find.byKey(const Key('calendar-quick-event-input'));
      await tester.enterText(input, '초안 유지');
      final edit = tester.state<EditableTextState>(find.byType(EditableText));
      for (final inset in [520.0, 320.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        tester.view.padding = const FakeViewPadding(top: 24);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('calendar-landscape-month')),
          inset == 520 ? findsNothing : findsOneWidget,
        );
        expect(input.hitTestable(), findsOneWidget);
        expect(
          tester.state<EditableTextState>(find.byType(EditableText)),
          same(edit),
        );
        expect(find.text('초안 유지'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'compact landscape keeps its single layout and active input above keyboard',
    (tester) async {
      _setViewport(tester, const Size(740, 400));
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        withShell: true,
      );
      final month = find.byKey(const Key('calendar-landscape-month'));
      expect(month, findsNothing);
      await tester.drag(
        find.byKey(const Key('calendar-scroll-view')),
        const Offset(0, 1000),
      );
      await tester.pumpAndSettle();
      final input = find.byKey(const Key('calendar-quick-event-input'));
      await tester.enterText(input, '유지할 일정');
      final edit = tester.state<EditableTextState>(find.byType(EditableText));
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      tester.view.padding = const FakeViewPadding(top: 24);
      await tester.pumpAndSettle();
      expect(month, findsNothing);
      expect(input.hitTestable(), findsOneWidget);
      expect(tester.getRect(input).bottom, lessThanOrEqualTo(240));
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(edit),
      );
      expect(find.text('유지할 일정'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'vertical hinge remains between panes while editing a quick event',
    (tester) async {
      _setViewport(tester, const Size(900, 790));
      const hinge = Rect.fromLTWH(420, 0, 20, 790);
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        displayFeatures: [
          const ui.DisplayFeature(
            bounds: hinge,
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureHalfOpened,
          ),
        ],
        withShell: true,
      );
      final input = find.byKey(const Key('calendar-quick-event-input'));
      await tester.enterText(input, '경첩 확인');
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      tester.view.padding = const FakeViewPadding(top: 24);
      await tester.pumpAndSettle();
      for (final key in [
        'calendar-landscape-month',
        'calendar-landscape-detail',
        'calendar-quick-event-composer',
      ]) {
        expect(tester.getRect(find.byKey(Key(key))).overlaps(hinge), isFalse);
      }
      expect(input.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewPadding);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewInsets);
}
