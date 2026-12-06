import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/date/app_date_policy.dart';
import '../../couple/application/couple_controller.dart';
import '../../story_loops/application/story_loop_detail_provider.dart';
import '../../story_loops/application/story_loop_month_summary_provider.dart';
import '../../story_loops/data/story_loop_detail_state.dart';
import 'couple_calendar_event_provider.dart';
import 'couple_default_calendar_event_resolver.dart';
import 'couple_member_birthday_provider.dart';

final calendarDateHasContentProvider = FutureProvider.autoDispose
    .family<bool, DateTime>((ref, date) async {
      final normalizedDate = calendarDateOnly(date);
      final couple = await ref.watch(coupleControllerProvider.future);
      if (!ref.mounted ||
          couple == null ||
          !couple.canReadSharedData ||
          !couple.hasRelationshipStartDate ||
          normalizedDate.isBefore(
            calendarDateOnly(couple.relationshipStartDate!),
          )) {
        return false;
      }
      final resolver = const CoupleDefaultCalendarEventResolver();
      if (resolver
          .resolve(
            relationshipStartDate: couple.relationshipStartDate!,
            date: normalizedDate,
            birthdays: const [],
          )
          .isNotEmpty) {
        return true;
      }

      final month = calendarMonthOnly(normalizedDate);
      final monthEventsProvider = coupleCalendarEventMonthProvider(month);
      if (ref.exists(monthEventsProvider)) {
        final events = ref.watch(monthEventsProvider);
        if (!events.isLoading &&
            !events.hasError &&
            (events.asData?.value.any(
                  (event) =>
                      calendarDateOnly(event.occurrenceDate) == normalizedDate,
                ) ??
                false)) {
          return true;
        }
      }
      final monthSummaryProvider = storyLoopMonthSummaryByDateProvider(month);
      if (ref.exists(monthSummaryProvider)) {
        final summaries = ref.watch(monthSummaryProvider);
        final day = summaries.asData?.value[normalizedDate];
        if (!summaries.isLoading &&
            !summaries.hasError &&
            day != null &&
            (day.cardCount > 0 || day.cards.isNotEmpty)) {
          return true;
        }
      }
      final birthdaysFuture = ref.watch(coupleMemberBirthdayProvider.future);
      final eventsFuture = ref.watch(
        coupleCalendarEventDateProvider(normalizedDate).future,
      );
      final storyFuture = ref.watch(
        storyLoopDetailProvider(normalizedDate).future,
      );
      final checks = <Future<bool>>[
        () async {
          final birthdays = await birthdaysFuture;
          return resolver
              .resolve(
                relationshipStartDate: couple.relationshipStartDate!,
                date: normalizedDate,
                birthdays: birthdays,
              )
              .isNotEmpty;
        }(),
        eventsFuture.then((events) => events.isNotEmpty),
        storyFuture.then(
          (state) => switch (state) {
            LoadedStoryLoopDetailState(:final detail) =>
              detail.cardCount > 0 ||
                  detail.cards.isNotEmpty ||
                  detail.question != null,
            _ => false,
          },
        ),
      ];
      Object? firstError;
      StackTrace? firstStack;
      final result = Completer<bool>();
      var remaining = checks.length;
      for (final check in checks) {
        unawaited(
          AsyncValue.guard(() => check).then((value) {
            if (result.isCompleted) return;
            if (value.asData?.value == true) {
              result.complete(true);
              return;
            }
            if (value.hasError && firstError == null) {
              firstError = value.error;
              firstStack = value.stackTrace;
            }
            if (--remaining == 0) {
              if (firstError != null) {
                result.completeError(firstError!, firstStack);
              } else {
                result.complete(false);
              }
            }
          }),
        );
      }
      return result.future;
    }, retry: (_, _) => null);
