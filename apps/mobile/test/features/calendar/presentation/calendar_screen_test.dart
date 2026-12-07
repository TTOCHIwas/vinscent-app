// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;

import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:vinscent/core/presentation/widgets/app_horizontal_page_transition.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/calendar/application/couple_default_calendar_event_resolver.dart';
import 'package:vinscent/features/calendar/data/calendar_cell_preview_mode.dart';
import 'package:vinscent/features/calendar/data/couple_member_birthday.dart';
import 'package:vinscent/features/calendar/presentation/calendar_month_layout_metrics.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_detail_date_header.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_month_card_preview.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_month_event_indicator.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_month_story_cell.dart';
import 'package:vinscent/features/calendar/presentation/calendar_screen.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';
import 'package:vinscent/features/story_loops/data/story_loop_month_summary_day.dart';
import 'package:vinscent/features/story_loops/data/story_loop_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_status.dart';
import 'package:vinscent/features/monthly_retrospective/data/monthly_retrospective.dart';

import '../../../support/story_loop_fixtures.dart';
import 'calendar_screen_test_support.dart';

MonthlyRetrospective _retrospective({
  bool hasRecords = true,
  String availableUntil = '2026-11-01T00:00:00Z',
}) => MonthlyRetrospective.fromJson({
  'couple_id': 'couple-id',
  'month': '2026-09-01',
  'available_until': availableUntil,
  'recorded_days': 2,
  'card_count': null,
  'card_count_complete': false,
  'completed_questions': 0,
  'has_records': hasRecords,
  'ai_enabled': false,
  'title': '우리의 9월',
  'summary': null,
  'content_status': 'basic',
  'moments': [],
  'conversation': null,
  'reflection': {
    'id': 'r1',
    'question': '다음 달 함께하고 싶은 일은?',
    'source': 'basic',
    'my_answer': null,
    'partner_answer': null,
    'partner_answer_exists': false,
    'version': 0,
  },
});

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

  for (final size in [const Size(1240, 790), const Size(740, 400)]) {
    testWidgets('quick event input stays clear of floating dock in $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        initialDate: DateTime(2026, 5, 31),
        withShell: true,
      );
      final composer = find.byKey(const Key('calendar-quick-event-composer'));
      if (composer.evaluate().isEmpty) {
        await tester.drag(
          find.byKey(const Key('calendar-scroll-view')),
          const Offset(0, 1000),
        );
        await tester.pumpAndSettle();
      }
      final dock = tester.getRect(find.byType(AppBottomBar));
      expect(tester.getRect(find.byType(CalendarScreen)).width, size.width);
      expect(tester.getRect(composer).overlaps(dock), isFalse);
      await tester.enterText(
        find.byKey(const Key('calendar-quick-event-input')),
        '오후 7시 약속',
      );
      expect(find.text('오후 7시 약속'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'landscape detail swipes one day, crosses month and respects the relationship boundary',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      final router = await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        relationshipStartDate: DateTime(2026, 5, 30),
        initialDate: DateTime(2026, 5, 31),
      );
      final detail = find.byKey(const Key('calendar-landscape-detail'));
      Future<void> swipe(double dx) async {
        final rect = tester.getRect(detail);
        await tester.dragFrom(
          Offset(rect.center.dx, rect.bottom - 40),
          Offset(dx, 0),
        );
        await tester.pumpAndSettle();
      }

      await swipe(-220);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['date'],
        '2026-06-01',
      );
      expect(find.byKey(const Key('calendar-landscape-month')), findsOneWidget);
      await swipe(220);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['date'],
        '2026-05-31',
      );
      await swipe(220);
      await swipe(220);
      expect(
        router.routeInformationProvider.value.uri.queryParameters['date'],
        '2026-05-30',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('landscape detail ignores vertical, short and cancelled drags', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1240, 790);
    final router = await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      initialDate: DateTime(2026, 5, 31),
    );
    final detail = find.byKey(const Key('calendar-landscape-detail'));
    Offset start() => tester.getRect(detail).center;
    await tester.dragFrom(start(), const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.dragFrom(start(), const Offset(-50, 0));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(start());
    await gesture.moveBy(const Offset(-120, 0));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.queryParameters['date'],
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'landscape selection keeps the month and moves the quick draft through rotation',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
      expect(find.byKey(const Key('calendar-landscape-month')), findsOneWidget);
      expect(
        find.byKey(const Key('calendar-landscape-detail')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('calendar-quick-event-input')),
        findsOneWidget,
      );
      await tester.tap(find.text('5').first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('calendar-landscape-month')), findsOneWidget);
      final input = find.byKey(
        const Key('calendar-quick-event-input'),
        skipOffstage: false,
      );
      await tester.enterText(input, '오후 7시 함께 산책');
      final before = tester.state<EditableTextState>(
        find.byType(EditableText, skipOffstage: false),
      );
      tester.view.physicalSize = const Size(790, 1240);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('calendar-landscape-month')), findsNothing);
      expect(tester.widget<TextField>(input).controller!.text, '오후 7시 함께 산책');
      expect(
        tester.state<EditableTextState>(
          find.byType(EditableText, skipOffstage: false),
        ),
        same(before),
      );
      tester.view.physicalSize = const Size(1240, 790);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(input).controller!.text, '오후 7시 함께 산책');
      expect(
        find.byKey(const Key('calendar-quick-event-input')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'a visible month card opens detail before its detail request finishes',
    (tester) async {
      final pending = Completer<StoryLoopDetail?>();
      final date = DateTime(2026, 5, 5);
      final repository = _DelayedStoryRepository(
        pending.future,
        hasMonthCard: true,
      );
      await pumpCalendar(tester, repository: repository);
      final scroll = find.byKey(const Key('calendar-scroll-view'));
      await tester.drag(scroll, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      final metrics = CalendarMonthLayoutMetrics.forViewport(
        tester.getSize(scroll).height,
      );
      expect(
        tester.widget<CustomScrollView>(scroll).controller!.offset,
        closeTo(metrics.weeklyScrollOffset, 0.5),
      );
      expect(pending.isCompleted, isFalse);
      pending.complete(sampleStoryLoopDetail(coupleDate: date));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('calendar-story-card-card-1')),
        findsOneWidget,
      );
    },
  );

  testWidgets('주간 모드에서 아래쪽 주의 날짜가 보이고 눌린다', (tester) async {
    final router = await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
    );
    await tester.tap(find.text('10').first);
    await tester.pumpAndSettle();
    final nextDay = find.byKey(
      const ValueKey('calendar-month-story-cell-empty-2026-05-11'),
    );
    final dayLabel = find.descendant(of: nextDay, matching: find.text('11'));
    expect(dayLabel.hitTestable(), findsOneWidget);
    await tester.tap(dayLabel);
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.queryParameters['date'],
      '2026-05-11',
    );
  });
  testWidgets('확장 드래그 입력이 취소되면 시작 크기로 복원한다', (tester) async {
    await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
    final scroll = find.byKey(const Key('calendar-scroll-view'));
    final controller = tester.widget<CustomScrollView>(scroll).controller!;
    final startOffset = controller.offset;
    final gesture = await tester.startGesture(
      tester.getTopLeft(scroll) + const Offset(200, 120),
    );
    await gesture.moveBy(const Offset(0, 220));
    await tester.pump();
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(startOffset, 1));
  });
  testWidgets(
    'keeps expansion on a load failure and retries the selected date',
    (tester) async {
      await pumpCalendar(
        tester,
        repository: FlakyStoryLoopReadRepository(entry: completedDetail),
      );
      final scroll = find.byKey(const Key('calendar-scroll-view'));
      await tester.drag(scroll, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CustomScrollView>(scroll).controller!.offset,
        closeTo(0, 0.5),
      );
      expect(find.text('기록과 일정을 확인하지 못했어요. 날짜를 다시 눌러 주세요'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(scroll)).removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').first);
      await tester.pumpAndSettle();
      final metrics = CalendarMonthLayoutMetrics.forViewport(
        tester.getSize(scroll).height,
      );
      expect(
        tester.widget<CustomScrollView>(scroll).controller!.offset,
        closeTo(metrics.weeklyScrollOffset, 0.5),
      );
    },
  );

  testWidgets(
    'ignores an older content result after another date is selected',
    (tester) async {
      final pending = Completer<StoryLoopDetail?>();
      await pumpCalendar(
        tester,
        repository: _DelayedStoryRepository(pending.future),
      );
      final scroll = find.byKey(const Key('calendar-scroll-view'));
      await tester.drag(scroll, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').first);
      await tester.pump();
      await tester.tap(find.text('9').first);
      await tester.pumpAndSettle();
      pending.complete(completedDetail);
      await tester.pumpAndSettle();
      expect(
        tester.widget<CustomScrollView>(scroll).controller!.offset,
        closeTo(0, 0.5),
      );
      expect(
        find.byKey(const Key('calendar-quick-event-input')).hitTestable(),
        findsOneWidget,
      );
    },
  );

  testWidgets('opens a birthday from the expanded calendar', (tester) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      memberBirthdays: [
        CoupleMemberBirthday(
          role: CoupleMemberRole.self,
          displayName: '나',
          birthDate: DateTime(1990, 5, 9),
        ),
      ],
    );
    final scroll = find.byKey(const Key('calendar-scroll-view'));
    await tester.drag(scroll, const Offset(0, 1000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9').first);
    await tester.pumpAndSettle();
    final metrics = CalendarMonthLayoutMetrics.forViewport(
      tester.getSize(scroll).height,
    );
    expect(
      tester.widget<CustomScrollView>(scroll).controller!.offset,
      closeTo(metrics.weeklyScrollOffset, 0.5),
    );
  });

  testWidgets(
    'keeps expanded rows usable and input visible with the keyboard open',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
      final scroll = find.byKey(const Key('calendar-scroll-view'));
      await tester.drag(scroll, const Offset(0, 1000));
      await tester.pumpAndSettle();
      final cell = find.byKey(
        const ValueKey('calendar-month-story-cell-empty-2026-05-09'),
      );
      expect(
        tester.getRect(find.text('31').first).bottom,
        lessThan(
          tester
              .getRect(find.byKey(const Key('calendar-quick-event-composer')))
              .top,
        ),
      );
      await tester.tap(find.byKey(const Key('calendar-quick-event-input')));
      tester.view.viewInsets = FakeViewPadding(
        bottom: 280 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.widget<CustomScrollView>(scroll).controller!.offset,
        closeTo(0, 0.5),
      );
      expect(
        tester.getSize(cell).height,
        greaterThanOrEqualTo(CalendarMonthLayoutMetrics.standardRowHeight),
      );
      expect(
        find.byKey(const Key('calendar-quick-event-add')).hitTestable(),
        findsOneWidget,
      );
    },
  );

  for (final size in [const Size(360, 600), const Size(800, 360)]) {
    testWidgets('keeps a short calendar usable with a keyboard at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        memberBirthdays: [
          CoupleMemberBirthday(
            role: CoupleMemberRole.self,
            displayName: '나',
            birthDate: DateTime(1990, 5, 9),
          ),
        ],
      );
      final scroll = find.byKey(const Key('calendar-scroll-view'));
      await tester.drag(scroll, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar-quick-event-input')));
      tester.view.viewInsets = FakeViewPadding(
        bottom: size.height / 2 * tester.view.devicePixelRatio,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const Key('calendar-quick-event-add')).hitTestable(),
        findsOneWidget,
      );
      expect(
        tester
            .widget<CustomScrollView>(
              find.byKey(const Key('calendar-scroll-view')),
            )
            .controller!
            .offset,
        closeTo(0, 0.5),
      );
    });
  }

  testWidgets('keeps an empty selected date expanded with quick event input', (
    tester,
  ) async {
    final router = await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
    );
    final scroll = find.byKey(const Key('calendar-scroll-view'));
    await tester.drag(scroll, const Offset(0, 1000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9').first);
    await tester.pumpAndSettle();
    expect(
      tester.widget<CustomScrollView>(scroll).controller!.offset,
      closeTo(0, 0.5),
    );
    expect(
      router.routeInformationProvider.value.uri.queryParameters['date'],
      '2026-05-09',
    );
    expect(
      find.byKey(const Key('calendar-quick-event-input')).hitTestable(),
      findsOneWidget,
    );
  });

  for (final mode in CalendarCellPreviewMode.values) {
    testWidgets('opens a date with records while expanded in ${mode.name}', (
      tester,
    ) async {
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(
          details: {DateTime(2026, 5, 5): completedDetail},
        ),
        previewMode: mode,
      );
      final scroll = find.byKey(const Key('calendar-scroll-view'));
      await tester.drag(scroll, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').first);
      await tester.pumpAndSettle();
      final metrics = CalendarMonthLayoutMetrics.forViewport(
        tester.getSize(scroll).height,
      );
      expect(
        tester.widget<CustomScrollView>(scroll).controller!.offset,
        closeTo(metrics.weeklyScrollOffset, 0.5),
      );
      expect(
        find.byKey(const Key('calendar-quick-event-input')).hitTestable(),
        findsNothing,
      );
    });

    testWidgets('opens a date with an event while expanded in ${mode.name}', (
      tester,
    ) async {
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        previewMode: mode,
        calendarEvents: [
          calendarEvent(id: 'event', title: '산책', date: DateTime(2026, 5, 9)),
        ],
      );
      final scroll = find.byKey(const Key('calendar-scroll-view'));
      await tester.drag(scroll, const Offset(0, 1000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('9').first);
      await tester.pumpAndSettle();
      final metrics = CalendarMonthLayoutMetrics.forViewport(
        tester.getSize(scroll).height,
      );
      expect(
        tester.widget<CustomScrollView>(scroll).controller!.offset,
        closeTo(metrics.weeklyScrollOffset, 0.5),
      );
    });
  }

  for (final width in [320.0, 390.0]) {
    testWidgets(
      'keeps month centered at $width with and without recap action',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await pumpCalendar(
          tester,
          repository: FakeStoryLoopReadRepository(),
          today: DateTime(2026, 10, 10),
          initialDate: DateTime(2026, 9, 7),
          relationshipStartDate: DateTime(2026, 1, 1),
          retrospective: _retrospective(),
          textScaleFactor: 1.6,
        );
        expect(
          find.byKey(const Key('calendar-monthly-retrospective')),
          findsOneWidget,
        );
        expect(find.byIcon(LucideIcons.bookHeart), findsOneWidget);
        expect(find.byTooltip('월간 회고'), findsOneWidget);
        expect(
          tester.getSize(
            find.byKey(const Key('calendar-monthly-retrospective')),
          ),
          const Size(44, 44),
        );
        expect(
          tester.getCenter(find.text('2026년 09월')).dx,
          closeTo(width / 2, 0.5),
        );
        await tester.tap(find.byKey(const Key('calendar-next-month')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('calendar-monthly-retrospective')),
          findsNothing,
        );
        expect(
          tester.getCenter(find.text('2026년 10월')).dx,
          closeTo(width / 2, 0.5),
        );
        expect(
          tester
              .getRect(find.byKey(const Key('calendar-cell-preview-filter')))
              .right,
          lessThanOrEqualTo(
            tester
                .getRect(find.byKey(const Key('calendar-previous-month')))
                .left,
          ),
        );
        await tester.tap(find.byKey(const Key('calendar-previous-month')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('calendar-monthly-retrospective')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('calendar-previous-month')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('calendar-monthly-retrospective')),
          findsNothing,
        );
        expect(
          tester.getCenter(find.text('2026년 08월')).dx,
          closeTo(width / 2, 0.5),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('hides recap for an empty or expired month', (tester) async {
    for (final retrospective in [
      _retrospective(hasRecords: false),
      _retrospective(availableUntil: '2026-10-01T00:00:00Z'),
      _retrospective(availableUntil: '2026-10-10T01:00:00Z'),
    ]) {
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        today: DateTime(2026, 10, 10),
        initialDate: DateTime(2026, 9, 7),
        retrospective: retrospective,
      );
      expect(
        find.byKey(const Key('calendar-monthly-retrospective')),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    }
  });
  testWidgets(
    'opens last month recap left of add and restores the calendar date and scroll',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        today: DateTime(2026, 10, 10),
        initialDate: DateTime(2026, 9, 7),
        relationshipStartDate: DateTime(2026, 1, 1),
        retrospective: _retrospective(),
      );
      final recap = tester.getRect(
        find.byKey(const Key('calendar-monthly-retrospective')),
      );
      final add = tester.getRect(find.byKey(const Key('calendar-add-event')));
      final next = tester.getRect(find.byKey(const Key('calendar-next-month')));
      expect(recap.right, lessThanOrEqualTo(add.left));
      expect(next.right, lessThanOrEqualTo(recap.left));
      final scroll = tester
          .widget<CustomScrollView>(
            find.byKey(const Key('calendar-scroll-view')),
          )
          .controller!;
      final offset = scroll.offset;
      await tester.tap(find.byKey(const Key('calendar-monthly-retrospective')));
      await tester.pumpAndSettle();
      expect(router.canPop(), isTrue);
      expect(find.text('2026년 09월').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('뒤로가기'));
      await tester.pumpAndSettle();
      expect(find.text('2026년 09월'), findsOneWidget);
      expect(find.text('9월 7일'), findsOneWidget);
      expect(scroll.offset, offset);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'calendar recap back keeps the draft on cancel and returns on discard',
    (tester) async {
      final router = await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        retrospective: _retrospective(),
        today: DateTime(2026, 10, 10),
        initialDate: DateTime(2026, 9, 7),
      );
      await tester.tap(find.byKey(const Key('calendar-monthly-retrospective')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('monthly-reflection')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), '작성 중인 한마디');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('뒤로가기'));
      await tester.pumpAndSettle();
      expect(find.text('작성 중인 답변이 있어요'), findsOneWidget);
      await tester.tap(find.text('계속 작성'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField))
            .controller!
            .text,
        '작성 중인 한마디',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/calendar');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('repeated recap back closes only one route', (tester) async {
    final router = await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      retrospective: _retrospective(),
      today: DateTime(2026, 10, 10),
      initialDate: DateTime(2026, 9, 7),
    );
    await tester.tap(find.byKey(const Key('calendar-monthly-retrospective')));
    await tester.pumpAndSettle();
    final back = tester.widget<IconButton>(
      find
          .ancestor(
            of: find.byTooltip('뒤로가기'),
            matching: find.byType(IconButton),
          )
          .first,
    );
    back.onPressed!();
    back.onPressed!();
    await tester.pumpAndSettle();
    expect(router.canPop(), isFalse);
    expect(find.byKey(const Key('calendar-scroll-view')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('keeps the date label inside its marker when text is enlarged', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        // ignore: deprecated_member_use
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ko')],
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: Center(
          child: SizedBox(
            width: 52,
            height: 72,
            child: CalendarMonthStoryCell(
              date: DateTime(2026, 5, 10),
              textColor: AppColors.textPrimary,
              isSelected: true,
              summary: null,
            ),
          ),
        ),
      ),
    );

    final textFinder = find.text('10');
    final text = tester.widget<Text>(textFinder);
    final context = tester.element(textFinder);
    final style = DefaultTextStyle.of(context).style.merge(text.style);
    final painter = TextPainter(
      text: TextSpan(text: '10', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    addTearDown(painter.dispose);

    expect(text.style?.height, 1);
    expect(text.style?.fontSize, 12);
    final marker = tester.widget<DecoratedBox>(
      find.ancestor(of: textFinder, matching: find.byType(DecoratedBox)).first,
    );
    expect((marker.decoration as BoxDecoration).color, AppColors.actionPrimary);
    expect(text.style?.color, AppColors.textInverse);
    expect(painter.height, lessThanOrEqualTo(16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('selects today and loads its detail on entry', (tester) async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 10): todayPendingDetail},
    );
    await pumpCalendar(tester, repository: repository);

    expect(find.text('2026년 05월'), findsOneWidget);
    expect(find.text('날짜를 선택해 주세요'), findsNothing);
    expect(find.text('today history question'), findsOneWidget);
    expect(repository.requestedMonths, [DateTime(2026, 5)]);
    expect(repository.requestedDetailDates, [DateTime(2026, 5, 10)]);
    expect(
      circularDecorations(
        tester,
        find.byKey(
          const ValueKey('calendar-month-story-cell-empty-2026-05-10'),
        ),
      ).map((decoration) => decoration.color),
      contains(AppColors.brandAccent),
    );
  });

  testWidgets('selects the date supplied by the route on entry', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 9): todayPendingDetail},
    );
    await pumpCalendar(
      tester,
      repository: repository,
      relationshipStartDate: DateTime(2026, 5, 1),
      initialDate: DateTime(2026, 5, 9),
    );

    expect(repository.requestedDetailDates, [DateTime(2026, 5, 9)]);
    expect(
      circularDecorations(
        tester,
        find.byKey(
          const ValueKey('calendar-month-story-cell-empty-2026-05-09'),
        ),
      ).map((decoration) => decoration.color),
      contains(AppColors.actionPrimary),
    );
  });

  testWidgets('opens the weekly detail state when a date is tapped', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository();
    final router = await pumpCalendar(
      tester,
      repository: repository,
      relationshipStartDate: DateTime(2026, 5, 1),
    );
    final scrollFinder = find.byKey(const Key('calendar-scroll-view'));
    final scrollView = tester.widget<CustomScrollView>(scrollFinder);
    final metrics = CalendarMonthLayoutMetrics.forViewport(
      tester.getSize(scrollFinder).height,
    );

    expect(
      scrollView.controller!.offset,
      closeTo(metrics.standardScrollOffset, 0.5),
    );

    await tester.tap(find.text('9').first);
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.toString(),
      '/calendar?date=2026-05-09',
    );
    expect(repository.requestedDetailDates, contains(DateTime(2026, 5, 9)));
    expect(find.text('5월 9일'), findsOneWidget);
    expect(
      scrollView.controller!.offset,
      closeTo(metrics.weeklyScrollOffset, 0.5),
    );
  });

  testWidgets('resets the viewport when the routed date changes', (
    tester,
  ) async {
    final routeDate = ValueNotifier<DateTime?>(DateTime(2026, 5, 9));
    addTearDown(routeDate.dispose);
    final repository = FakeStoryLoopReadRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      relationshipStartDate: DateTime(2026, 5, 1),
      routeDate: routeDate,
    );

    final scrollFinder = find.byKey(const Key('calendar-scroll-view'));
    final scrollView = tester.widget<CustomScrollView>(scrollFinder);
    final metrics = CalendarMonthLayoutMetrics.forViewport(
      tester.getSize(scrollFinder).height,
    );

    await tester.drag(scrollFinder, const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(scrollView.controller!.offset, closeTo(0, 0.5));

    routeDate.value = DateTime(2026, 5, 8);
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, contains(DateTime(2026, 5, 8)));
    expect(
      scrollView.controller!.offset,
      closeTo(metrics.standardScrollOffset, 0.5),
    );
  });

  testWidgets('reopens a routed date after browsing away inside calendar', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository();
    final router = await pumpCalendar(
      tester,
      repository: repository,
      relationshipStartDate: DateTime(2026, 5, 1),
    );

    await tester.tap(find.text('9').first);
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.toString(),
      '/calendar?date=2026-05-09',
    );

    router.go('/calendar?date=2026-05-10');
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 9),
    ]);
    expect(
      circularDecorations(
        tester,
        find.byKey(
          const ValueKey('calendar-month-story-cell-empty-2026-05-10'),
        ),
      ).map((decoration) => decoration.color),
      contains(AppColors.brandAccent),
    );
  });

  testWidgets('fills and left aligns the selected date header', (tester) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      relationshipStartDate: DateTime(2026, 5, 1),
    );

    final scrollView = find.byKey(const Key('calendar-scroll-view'));
    final header = find.byType(CalendarDetailDateHeader);
    final dateText = find.descendant(of: header, matching: find.text('5월 10일'));
    final metadataText = find.descendant(
      of: header,
      matching: find.text('2026 · 일요일'),
    );

    expect(tester.getSize(header).width, tester.getSize(scrollView).width);
    expect(
      tester.getTopLeft(dateText).dx,
      closeTo(tester.getTopLeft(scrollView).dx + 20, 0.5),
    );
    final headerRect = tester.getRect(header);
    final topGap = tester.getRect(dateText).top - headerRect.top;
    final bottomGap = headerRect.bottom - tester.getRect(metadataText).bottom;
    expect(topGap, closeTo(bottomGap, 0.5));
  });

  testWidgets('shows default anniversaries in the selected date header', (
    tester,
  ) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      relationshipStartDate: DateTime(2026, 5, 1),
    );

    final header = find.byType(CalendarDetailDateHeader);
    final anniversaryLabel = find.descendant(
      of: header,
      matching: find.text('10일'),
    );

    expect(anniversaryLabel, findsOneWidget);
    expect(
      find.descendant(
        of: header,
        matching: find.byIcon(LucideIcons.calendarHeart),
      ),
      findsOneWidget,
    );
    expect(tester.widget<Text>(anniversaryLabel).style?.fontSize, 20);
    expect(
      find.byKey(const Key('calendar-detail-default-event-labels')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('calendar-event-detail-list')), findsNothing);
  });

  testWidgets('shows a member birthday as a default calendar event', (
    tester,
  ) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      relationshipStartDate: DateTime(2026, 5, 2),
      memberBirthdays: [
        CoupleMemberBirthday(
          role: CoupleMemberRole.self,
          displayName: '또치',
          birthDate: DateTime(1990, 5, 10),
        ),
      ],
    );

    final header = find.byType(CalendarDetailDateHeader);
    expect(
      find.descendant(of: header, matching: find.text('내 생일')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: header, matching: find.byIcon(LucideIcons.cakeSlice)),
      findsOneWidget,
    );
    expect(find.byKey(const Key('calendar-event-detail-list')), findsNothing);
  });

  testWidgets('stacks default anniversaries on a narrow enlarged-text header', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              final events = [
                CoupleDefaultCalendarEventOccurrence(
                  kind: CoupleDefaultCalendarEventKind.relationshipAnniversary,
                  label: '1주년',
                  date: DateTime(2026, 5, 10),
                ),
                CoupleDefaultCalendarEventOccurrence(
                  kind: CoupleDefaultCalendarEventKind.relationshipAnniversary,
                  label: '400일',
                  date: DateTime(2026, 5, 10),
                ),
              ];
              return CalendarDetailDateHeader(
                date: DateTime(2026, 5, 10),
                defaultEvents: events,
                height: CalendarDetailDateHeader.resolveExtent(
                  context,
                  defaultEvents: events,
                ),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('1주년'), findsOneWidget);
    expect(find.text('400일'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the calendar readable on a narrow enlarged-text screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      textScaleFactor: 1.3,
      calendarEvents: [
        calendarEvent(
          id: 'long-event',
          title: '함께 오래 기억하고 싶은 아주 긴 일정 제목',
          date: DateTime(2026, 5, 10),
        ),
      ],
    );

    expect(find.text('2026년 05월'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('swipes the selected-day detail one day at a time', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      relationshipStartDate: DateTime(2026, 5, 9),
    );
    final swipeRegion = find.byKey(
      const Key('calendar-detail-date-swipe-region'),
    );

    await tester.fling(swipeRegion, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 9),
    ]);
    expect(
      circularDecorations(
        tester,
        find.byKey(
          const ValueKey('calendar-month-story-cell-empty-2026-05-09'),
        ),
      ).map((decoration) => decoration.color),
      contains(AppColors.actionPrimary),
    );

    await tester.fling(swipeRegion, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 9),
    ]);

    await tester.fling(swipeRegion, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 9),
    ]);
    expect(
      circularDecorations(
        tester,
        find.byKey(
          const ValueKey('calendar-month-story-cell-empty-2026-05-10'),
        ),
      ).map((decoration) => decoration.color),
      contains(AppColors.brandAccent),
    );

    await tester.fling(swipeRegion, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 9),
    ]);
    expect(
      circularDecorations(
        tester,
        find.byKey(
          const ValueKey('calendar-month-story-cell-empty-2026-05-11'),
        ),
      ).map((decoration) => decoration.color),
      contains(AppColors.actionPrimary),
    );
  });

  testWidgets('ignores a short fast date flick', (tester) async {
    final repository = FakeStoryLoopReadRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      relationshipStartDate: DateTime(2026, 5, 9),
    );

    await tester.fling(
      find.byKey(const Key('calendar-detail-date-swipe-region')),
      const Offset(64, 0),
      2000,
    );
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [DateTime(2026, 5, 10)]);
  });

  testWidgets('updates the visible month when a date swipe crosses a month', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      today: DateTime(2026, 6, 1),
    );

    await tester.fling(
      find.byKey(const Key('calendar-detail-date-swipe-region')),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('2026년 05월'), findsOneWidget);
    expect(repository.requestedMonths, [DateTime(2026, 6), DateTime(2026, 5)]);
    expect(repository.requestedDetailDates, [
      DateTime(2026, 6, 1),
      DateTime(2026, 5, 31),
    ]);
  });

  testWidgets(
    'moves the standard calendar one month while preserving the day',
    (tester) async {
      final repository = FakeStoryLoopReadRepository();
      await pumpCalendar(
        tester,
        repository: repository,
        today: DateTime(2026, 6, 2),
      );

      await tester.fling(
        find.byKey(const Key('calendar-month-swipe-region')),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('2026년 05월'), findsOneWidget);
      expect(repository.requestedMonths, [
        DateTime(2026, 6),
        DateTime(2026, 5),
      ]);
      expect(repository.requestedDetailDates, [
        DateTime(2026, 6, 2),
        DateTime(2026, 5, 2),
      ]);
    },
  );

  testWidgets(
    'prefetches adjacent month metadata and reuses it on navigation',
    (tester) async {
      final repository = FakeStoryLoopReadRepository();
      final eventRequests = <CalendarEventDateRange>[];
      final nextMonthEvent = calendarEvent(
        id: 'july-event',
        title: '미리 준비된 일정',
        date: DateTime(2026, 7, 10),
      );

      await pumpCalendar(
        tester,
        repository: repository,
        today: DateTime(2026, 7, 15),
        relationshipStartDate: DateTime(2026, 5, 1),
        initialDate: DateTime(2026, 6, 10),
        calendarEvents: [nextMonthEvent],
        calendarEventRequests: eventRequests,
      );

      expect(
        repository.requestedMonths,
        unorderedEquals([
          DateTime(2026, 5),
          DateTime(2026, 6),
          DateTime(2026, 7),
        ]),
      );
      expect(
        eventRequests,
        unorderedEquals([
          (startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 31)),
          (startDate: DateTime(2026, 6, 1), endDate: DateTime(2026, 6, 30)),
          (startDate: DateTime(2026, 7, 1), endDate: DateTime(2026, 7, 31)),
        ]),
      );

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();

      expect(
        find.byKey(const ValueKey('calendar-event-indicator-july-event')),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(
        eventRequests,
        unorderedEquals([
          (startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 31)),
          (startDate: DateTime(2026, 6, 1), endDate: DateTime(2026, 6, 30)),
          (startDate: DateTime(2026, 7, 1), endDate: DateTime(2026, 7, 31)),
          (startDate: DateTime(2026, 8, 1), endDate: DateTime(2026, 8, 31)),
        ]),
      );
    },
  );

  testWidgets(
    'slides horizontal calendar changes while keeping weekdays fixed',
    (tester) async {
      await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
      for (final key in [
        const Key('calendar-date-grid-transition'),
        const Key('calendar-detail-header-transition'),
        const Key('calendar-detail-content-transition'),
      ]) {
        final transition = tester.widget<AppHorizontalPageTransition>(
          find.byKey(key),
        );
        expect(transition.duration, const Duration(milliseconds: 240));
      }
      final swipeRegion = find.byKey(const Key('calendar-month-swipe-region'));

      await tester.fling(swipeRegion, const Offset(-300, 0), 1000);
      await tester.pump();

      expect(find.text('2026년 06월'), findsOneWidget);
      expect(find.byType(AppHorizontalPageTransition), findsWidgets);
      expect(find.byType(CalendarDetailDateHeader), findsNWidgets(2));
      expect(find.text('월'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byType(CalendarDetailDateHeader), findsOneWidget);
      expect(find.text('2026년 06월'), findsOneWidget);
    },
  );

  testWidgets('moves the weekly calendar by seven days', (tester) async {
    final repository = FakeStoryLoopReadRepository();
    await pumpCalendar(
      tester,
      repository: repository,
      relationshipStartDate: DateTime(2026, 5, 1),
    );
    final scrollView = tester.widget<CustomScrollView>(
      find.byKey(const Key('calendar-scroll-view')),
    );
    final metrics = CalendarMonthLayoutMetrics.forViewport(
      tester.getSize(find.byKey(const Key('calendar-scroll-view'))).height,
    );

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, -1000),
    );
    await tester.pumpAndSettle();
    expect(
      scrollView.controller!.offset,
      closeTo(metrics.weeklyScrollOffset, 0.5),
    );

    await tester.fling(
      find.byKey(const Key('calendar-month-swipe-region')),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('5월 17일'), findsOneWidget);
    expect(repository.requestedDetailDates, [DateTime(2026, 5, 10)]);
  });

  testWidgets('does not move before relationship start month', (tester) async {
    final repository = FakeStoryLoopReadRepository();

    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(find.text('2026년 05월'), findsOneWidget);
    expect(find.text('2026년 04월'), findsNothing);
    expect(repository.requestedMonths, [DateTime(2026, 5)]);
    expect(repository.requestedDetailDates, [DateTime(2026, 5, 10)]);
  });

  testWidgets('balances the filter and add actions around month navigation', (
    tester,
  ) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      relationshipStartDate: DateTime(2026, 5, 1),
    );

    final titleCenter = tester.getCenter(find.text('2026년 05월')).dx;
    final previousCenter = tester
        .getCenter(find.byKey(const Key('calendar-previous-month')))
        .dx;
    final nextCenter = tester
        .getCenter(find.byKey(const Key('calendar-next-month')))
        .dx;
    final addCenter = tester
        .getCenter(find.byKey(const Key('calendar-add-event')))
        .dx;
    final filterCenter = tester
        .getCenter(find.byKey(const Key('calendar-cell-preview-filter')))
        .dx;

    expect((previousCenter + nextCenter) / 2, closeTo(titleCenter, 0.5));
    expect(
      titleCenter,
      closeTo(
        tester.view.physicalSize.width / tester.view.devicePixelRatio / 2,
        0.5,
      ),
    );
    expect(addCenter, greaterThan(nextCenter));
    expect(
      filterCenter + addCenter,
      closeTo(
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
        0.5,
      ),
    );
  });

  testWidgets('selects a calendar cell preview mode from the header sheet', (
    tester,
  ) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      relationshipStartDate: DateTime(2026, 5, 1),
    );

    await tester.tap(find.byKey(const Key('calendar-cell-preview-filter')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('calendar-cell-preview-filter-sheet')),
      findsOneWidget,
    );
    expect(find.text('캘린더에 표시'), findsOneWidget);
    expect(find.text('모두'), findsOneWidget);
    expect(find.text('카드만'), findsOneWidget);
    expect(find.text('일정만'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('calendar-cell-preview-thumbnail-all')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('calendar-cell-preview-thumbnail-cards_only')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('calendar-cell-preview-thumbnail-events_only')),
      findsOneWidget,
    );
    final allThumbnailCenter = tester.getCenter(
      find.byKey(const ValueKey('calendar-cell-preview-thumbnail-all')),
    );
    final cardsThumbnailCenter = tester.getCenter(
      find.byKey(const ValueKey('calendar-cell-preview-thumbnail-cards_only')),
    );
    final eventsThumbnailCenter = tester.getCenter(
      find.byKey(const ValueKey('calendar-cell-preview-thumbnail-events_only')),
    );

    expect(allThumbnailCenter.dy, closeTo(cardsThumbnailCenter.dy, 0.5));
    expect(cardsThumbnailCenter.dy, closeTo(eventsThumbnailCenter.dy, 0.5));
    expect(allThumbnailCenter.dx, lessThan(cardsThumbnailCenter.dx));
    expect(cardsThumbnailCenter.dx, lessThan(eventsThumbnailCenter.dx));

    await tester.tap(
      find.byKey(const ValueKey('calendar-cell-preview-mode-cards_only')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('calendar-cell-preview-filter-sheet')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('calendar-cell-preview-filter')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('calendar-cell-preview-selected-cards_only')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('calendar-cell-preview-selected-all')),
      findsNothing,
    );
    final selectedMode = find.byKey(
      const ValueKey('calendar-cell-preview-selected-cards_only'),
    );
    final selectedContainer = tester.widget<Container>(selectedMode);
    final selectedDecoration = selectedContainer.decoration! as BoxDecoration;
    final selectedLabel = tester.widget<Text>(
      find.descendant(of: selectedMode, matching: find.text('카드만')),
    );

    expect(selectedDecoration.color, AppColors.selection);
    expect(selectedLabel.style?.color, AppColors.onSelection);
  });

  testWidgets(
    'cards-only filters event previews but keeps selected-day events',
    (tester) async {
      final date = DateTime(2026, 5, 10);
      final repository = FakeStoryLoopReadRepository(
        monthSummaries: {
          DateTime(2026, 5): [
            StoryLoopMonthSummaryDay(
              coupleDate: date,
              loopStatus: StoryLoopStatus.waitingPartnerCard,
              cardCount: 1,
              cards: [samplePreviewCard(previewPath: '')],
            ),
          ],
        },
      );
      final eventRequests = <CalendarEventDateRange>[];

      await pumpCalendar(
        tester,
        repository: repository,
        previewMode: CalendarCellPreviewMode.cardsOnly,
        calendarEvents: [
          calendarEvent(id: 'event-1', title: '함께 걷기', date: date),
        ],
        calendarEventRequests: eventRequests,
      );

      final cell = find.byKey(
        const ValueKey('calendar-month-story-cell-single-2026-05-10'),
      );
      expect(
        find.descendant(
          of: cell,
          matching: find.byType(CalendarMonthCardPreview),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: cell,
          matching: find.byType(CalendarMonthEventIndicator),
        ),
        findsNothing,
      );
      expect(find.text('함께 걷기'), findsOneWidget);
      expect(repository.requestedMonths, [DateTime(2026, 5)]);
      expect(eventRequests, [
        (startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 31)),
      ]);
    },
  );

  testWidgets('all mode reuses month events for the selected-day detail', (
    tester,
  ) async {
    final date = DateTime(2026, 5, 10);
    final eventRequests = <CalendarEventDateRange>[];

    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      previewMode: CalendarCellPreviewMode.all,
      calendarEvents: [
        calendarEvent(id: 'event-1', title: '함께 걷기', date: date),
      ],
      calendarEventRequests: eventRequests,
    );

    expect(eventRequests, [
      (startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 31)),
      (startDate: DateTime(2026, 6, 1), endDate: DateTime(2026, 6, 30)),
    ]);
    expect(find.text('함께 걷기'), findsOneWidget);
  });

  testWidgets(
    'events-only skips card month previews and keeps event previews',
    (tester) async {
      final date = DateTime(2026, 5, 10);
      final repository = FakeStoryLoopReadRepository(
        monthSummaries: {
          DateTime(2026, 5): [
            StoryLoopMonthSummaryDay(
              coupleDate: date,
              loopStatus: StoryLoopStatus.waitingPartnerCard,
              cardCount: 1,
              cards: [samplePreviewCard(previewPath: '')],
            ),
          ],
        },
      );
      final eventRequests = <CalendarEventDateRange>[];

      await pumpCalendar(
        tester,
        repository: repository,
        previewMode: CalendarCellPreviewMode.eventsOnly,
        calendarEvents: [
          calendarEvent(id: 'event-1', title: '함께 걷기', date: date),
        ],
        calendarEventRequests: eventRequests,
      );

      final cell = find.byKey(
        const ValueKey('calendar-month-story-cell-empty-2026-05-10'),
      );
      expect(
        find.descendant(
          of: cell,
          matching: find.byType(CalendarMonthCardPreview),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: cell,
          matching: find.byType(CalendarMonthEventIndicator),
        ),
        findsOneWidget,
      );
      expect(repository.requestedMonths, isEmpty);
      expect(eventRequests, [
        (startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 31)),
        (startDate: DateTime(2026, 6, 1), endDate: DateTime(2026, 6, 30)),
      ]);
    },
  );

  testWidgets(
    'waits for the preview preference before loading month previews',
    (tester) async {
      final previewMode = Completer<CalendarCellPreviewMode>();
      final repository = FakeStoryLoopReadRepository();
      final eventRequests = <CalendarEventDateRange>[];

      await pumpCalendar(
        tester,
        repository: repository,
        relationshipStartDate: DateTime(2026, 5, 1),
        previewModeResult: previewMode.future,
        calendarEventRequests: eventRequests,
      );

      expect(repository.requestedMonths, isEmpty);
      expect(eventRequests, [
        (startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 31)),
      ]);
      await tester.tap(find.byKey(const Key('calendar-cell-preview-filter')));
      await tester.pump();
      expect(
        find.byKey(const Key('calendar-cell-preview-filter-sheet')),
        findsNothing,
      );

      previewMode.complete(CalendarCellPreviewMode.cardsOnly);
      await tester.pumpAndSettle();

      expect(repository.requestedMonths, [DateTime(2026, 5)]);
      expect(eventRequests, [
        (startDate: DateTime(2026, 5, 1), endDate: DateTime(2026, 5, 31)),
      ]);
    },
  );

  testWidgets('moves to previous month after relationship start month', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository();

    await pumpCalendar(
      tester,
      repository: repository,
      today: DateTime(2026, 6, 2),
    );

    expect(find.text('2026년 06월'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(find.text('2026년 05월'), findsOneWidget);
    expect(repository.requestedMonths, [DateTime(2026, 6), DateTime(2026, 5)]);
    expect(repository.requestedDetailDates, [
      DateTime(2026, 6, 2),
      DateTime(2026, 5, 2),
    ]);
  });

  testWidgets('moves to a future month for shared schedules', (tester) async {
    final repository = FakeStoryLoopReadRepository();

    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(find.text('2026년 06월'), findsOneWidget);
    expect(find.text('2026년 05월'), findsNothing);
    expect(repository.requestedMonths, [DateTime(2026, 5)]);
    expect(repository.requestedDetailDates, [DateTime(2026, 5, 10)]);
  });

  testWidgets('does not add detail scrolling when empty content fits', (
    tester,
  ) async {
    await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
    final scrollFinder = find.byKey(const Key('calendar-scroll-view'));
    final scrollView = tester.widget<CustomScrollView>(scrollFinder);
    final metrics = CalendarMonthLayoutMetrics.forViewport(
      tester.getSize(scrollFinder).height,
    );

    expect(
      scrollView.controller!.position.maxScrollExtent,
      closeTo(metrics.weeklyScrollOffset, 0.5),
    );
  });

  testWidgets('does not add detail scrolling when cards and answers fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(
        details: {DateTime(2026, 5, 5): completedDetail},
      ),
      initialDate: DateTime(2026, 5, 5),
    );
    final scrollFinder = find.byKey(const Key('calendar-scroll-view'));
    final scrollView = tester.widget<CustomScrollView>(scrollFinder);
    final metrics = CalendarMonthLayoutMetrics.forViewport(
      tester.getSize(scrollFinder).height,
    );

    expect(
      scrollView.controller!.position.maxScrollExtent,
      closeTo(metrics.weeklyScrollOffset, 0.5),
    );
  });

  testWidgets('uses thresholds and moves only one calendar state per gesture', (
    tester,
  ) async {
    await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
    final scrollView = tester.widget<CustomScrollView>(
      find.byKey(const Key('calendar-scroll-view')),
    );
    final controller = scrollView.controller!;
    final metrics = CalendarMonthLayoutMetrics.forViewport(
      tester.getSize(find.byKey(const Key('calendar-scroll-view'))).height,
    );

    expect(controller.offset, closeTo(metrics.standardScrollOffset, 0.5));

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, 40),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(metrics.standardScrollOffset, 0.5));

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(0, 0.5));

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, -1000),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(metrics.standardScrollOffset, 0.5));

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, -1000),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(metrics.weeklyScrollOffset, 0.5));
  });

  testWidgets('resists small drags before snapping the calendar state', (
    tester,
  ) async {
    await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
    final scrollFinder = find.byKey(const Key('calendar-scroll-view'));
    final scrollView = tester.widget<CustomScrollView>(scrollFinder);
    final controller = scrollView.controller!;
    final startOffset = controller.offset;

    final gesture = await tester.startGesture(tester.getCenter(scrollFinder));
    await gesture.moveBy(const Offset(0, -24));
    await tester.pump();
    final recognizedStartOffset = controller.offset;

    await gesture.moveBy(const Offset(0, -16));
    await tester.pump();

    expect(controller.offset, closeTo(recognizedStartOffset, 0.5));

    await gesture.moveBy(const Offset(0, -24));
    await tester.pump();

    expect(controller.offset - recognizedStartOffset, inInclusiveRange(5, 8));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(controller.offset, closeTo(startOffset, 0.5));
  });

  testWidgets('does not rebuild the full screen while snapping states', (
    tester,
  ) async {
    await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());
    final rebuildMessages = <String>[];
    final previousDebugPrint = debugPrint;
    final previousDebugPrintRebuildDirtyWidgets = debugPrintRebuildDirtyWidgets;
    debugPrint = (message, {wrapWidth}) {
      if (message != null) {
        rebuildMessages.add(message);
      }
    };
    debugPrintRebuildDirtyWidgets = true;

    try {
      await tester.drag(
        find.byKey(const Key('calendar-scroll-view')),
        const Offset(0, 1000),
      );
      await tester.pumpAndSettle();
    } finally {
      debugPrint = previousDebugPrint;
      debugPrintRebuildDirtyWidgets = previousDebugPrintRebuildDirtyWidgets;
    }

    expect(
      rebuildMessages.where((message) => message.contains('CalendarScreen')),
      isEmpty,
    );
  });

  testWidgets(
    'keeps the date header pinned and hands detail scrolling off at its top',
    (tester) async {
      final repository = FakeStoryLoopReadRepository(
        details: {DateTime(2026, 5, 5): completedDetail},
      );
      await pumpCalendar(
        tester,
        repository: repository,
        initialDate: DateTime(2026, 5, 5),
      );
      final scrollFinder = find.byKey(const Key('calendar-scroll-view'));
      final scrollView = tester.widget<CustomScrollView>(scrollFinder);
      final controller = scrollView.controller!;
      final metrics = CalendarMonthLayoutMetrics.forViewport(
        tester.getSize(scrollFinder).height,
      );

      await tester.drag(scrollFinder, const Offset(0, -1000));
      await tester.pumpAndSettle();
      expect(controller.offset, closeTo(metrics.weeklyScrollOffset, 0.5));

      final headerTop = tester.getTopLeft(find.text('5월 5일')).dy;
      await tester.drag(scrollFinder, const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(metrics.weeklyScrollOffset));
      expect(tester.getTopLeft(find.text('5월 5일')).dy, closeTo(headerTop, 0.5));

      await tester.drag(scrollFinder, const Offset(0, 1000));
      await tester.pumpAndSettle();
      expect(controller.offset, closeTo(metrics.weeklyScrollOffset, 0.5));

      await tester.drag(scrollFinder, const Offset(0, 1000));
      await tester.pumpAndSettle();
      expect(controller.offset, closeTo(metrics.standardScrollOffset, 0.5));
    },
  );

  testWidgets('opens the shared event editor with the selected date', (
    tester,
  ) async {
    await pumpCalendar(tester, repository: FakeStoryLoopReadRepository());

    await tester.tap(find.byKey(const Key('calendar-add-event')));
    await tester.pumpAndSettle();

    expect(find.text('calendar event date 2026-05-10'), findsOneWidget);
  });
}

class _DelayedStoryRepository extends FakeStoryLoopReadRepository {
  _DelayedStoryRepository(this.pending, {bool hasMonthCard = false})
    : super(
        monthSummaries: {
          if (hasMonthCard)
            DateTime(2026, 5): [
              sampleMonthSummaryDay(coupleDate: DateTime(2026, 5, 5)),
            ],
        },
      );

  final Future<StoryLoopDetail?> pending;

  @override
  Future<StoryLoopDetail?> fetchDetail(DateTime date) =>
      date == DateTime(2026, 5, 5) ? pending : super.fetchDetail(date);
}
