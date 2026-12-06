import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/calendar/application/calendar_date_has_content_provider.dart';
import 'package:vinscent/features/calendar/application/couple_calendar_event_provider.dart';
import 'package:vinscent/features/calendar/application/couple_member_birthday_provider.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/story_loops/application/story_loop_detail_provider.dart';
import 'package:vinscent/features/story_loops/application/story_loop_month_summary_provider.dart';
import 'package:vinscent/features/story_loops/data/story_loop_detail_state.dart';
import 'package:vinscent/features/story_loops/data/story_loop_month_summary_day.dart';

import '../../../support/couple_fixtures.dart';
import '../../../support/story_loop_fixtures.dart';
import '../presentation/calendar_screen_test_support.dart' show calendarEvent;

void main() {
  final date = DateTime(2026, 7, 6);
  final month = DateTime(2026, 7);

  ProviderContainer containerFor({
    required Future<StoryLoopDetailState> Function() detail,
    bool hasEvent = false,
    bool hasMonthCard = false,
    Future<Map<DateTime, StoryLoopMonthSummaryDay>> Function()? monthSummary,
  }) => ProviderContainer(
    overrides: [
      coupleControllerProvider.overrideWithBuild(
        (ref, notifier) async => activeCouple(currentDate: date),
      ),
      coupleMemberBirthdayProvider.overrideWith((ref) async => []),
      coupleCalendarEventMonthProvider(month).overrideWith(
        (ref) async => hasEvent
            ? [calendarEvent(id: 'event', title: '일정', date: date)]
            : [],
      ),
      storyLoopMonthSummaryByDateProvider(month).overrideWith(
        (ref) async => monthSummary != null
            ? await monthSummary()
            : {if (hasMonthCard) date: sampleMonthSummaryDay(coupleDate: date)},
      ),
      storyLoopDetailProvider(date).overrideWith((ref) => detail()),
    ],
  );

  for (final source in ['month card', 'month event']) {
    test('opens from a loaded $source without requesting detail', () async {
      var detailCalls = 0;
      final container = containerFor(
        detail: () async {
          detailCalls++;
          throw StateError('detail must not block known content');
        },
        hasEvent: source == 'month event',
        hasMonthCard: source == 'month card',
      );
      addTearDown(container.dispose);
      final monthSub = container.listen(
        storyLoopMonthSummaryByDateProvider(month),
        (_, _) {},
      );
      final eventSub = container.listen(
        coupleCalendarEventMonthProvider(month),
        (_, _) {},
      );
      addTearDown(monthSub.close);
      addTearDown(eventSub.close);
      await container.read(storyLoopMonthSummaryByDateProvider(month).future);
      await container.read(coupleCalendarEventMonthProvider(month).future);

      expect(
        await container.read(calendarDateHasContentProvider(date).future),
        isTrue,
      );
      expect(detailCalls, 0);
    });
  }

  test('a loaded event resolves while unrelated detail is pending', () async {
    final pending = Completer<StoryLoopDetailState>();
    final container = containerFor(
      detail: () => pending.future,
      hasEvent: true,
    );
    addTearDown(container.dispose);
    expect(
      await container.read(calendarDateHasContentProvider(date).future),
      isTrue,
    );
    expect(pending.isCompleted, isFalse);
  });

  test('question-only detail opens even with no month card', () async {
    final container = containerFor(
      detail: () async => LoadedStoryLoopDetailState(
        targetDate: date,
        detail: sampleStoryLoopDetail(
          coupleDate: date,
          cards: [],
          cardCount: 0,
        ),
      ),
    );
    addTearDown(container.dispose);
    expect(
      await container.read(calendarDateHasContentProvider(date).future),
      isTrue,
    );
  });

  test('does not open from old month data during a deletion refresh', () async {
    var requests = 0;
    final pending = Completer<Map<DateTime, StoryLoopMonthSummaryDay>>();
    final container = containerFor(
      monthSummary: () async => requests++ == 0
          ? {date: sampleMonthSummaryDay(coupleDate: date)}
          : await pending.future,
      detail: () async => EmptyStoryLoopDetailState(
        targetDate: date,
        detail: sampleEmptyStoryLoopDetail(coupleDate: date),
      ),
    );
    addTearDown(container.dispose);
    final provider = storyLoopMonthSummaryByDateProvider(month);
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    container.invalidate(provider);
    expect(container.read(provider).isLoading, isTrue);
    expect(
      await container.read(calendarDateHasContentProvider(date).future),
      isFalse,
    );
    pending.complete({});
  });

  test('a positive event safely consumes a later detail error', () async {
    final pending = Completer<StoryLoopDetailState>();
    final container = containerFor(
      detail: () => pending.future,
      hasEvent: true,
    );
    addTearDown(container.dispose);
    expect(
      await container.read(calendarDateHasContentProvider(date).future),
      isTrue,
    );
    pending.completeError(StateError('late failure'));
    await Future<void>.delayed(Duration.zero);
  });

  test('an empty date remains expanded after all checks complete', () async {
    final container = containerFor(
      detail: () async => EmptyStoryLoopDetailState(
        targetDate: date,
        detail: sampleEmptyStoryLoopDetail(coupleDate: date),
      ),
    );
    addTearDown(container.dispose);
    expect(
      await container.read(calendarDateHasContentProvider(date).future),
      isFalse,
    );
  });

  test(
    'an unknown date propagates errors rather than treating them as empty',
    () async {
      final container = containerFor(
        detail: () async => throw StateError('offline'),
      );
      addTearDown(container.dispose);
      await expectLater(
        container.read(calendarDateHasContentProvider(date).future),
        throwsStateError,
      );
    },
  );
}
