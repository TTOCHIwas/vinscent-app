import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/date/app_date_policy.dart';
import '../../couple/application/couple_controller.dart';
import '../../story_loops/application/story_loop_detail_provider.dart';
import '../../story_loops/data/story_loop_detail_state.dart';
import 'couple_calendar_event_provider.dart';
import 'couple_default_calendar_event_resolver.dart';
import 'couple_member_birthday_provider.dart';

final calendarDateHasContentProvider = FutureProvider.autoDispose
    .family<bool, DateTime>((ref, date) async {
      final normalizedDate = calendarDateOnly(date);
      final coupleFuture = ref.watch(coupleControllerProvider.future);
      final birthdaysFuture = ref.watch(coupleMemberBirthdayProvider.future);
      final eventsFuture = ref.watch(
        coupleCalendarEventDateProvider(normalizedDate).future,
      );
      final storyFuture = ref.watch(
        storyLoopDetailProvider(normalizedDate).future,
      );
      final checks = <Future<bool>>[
        () async {
          final couple = await coupleFuture;
          final birthdays = await birthdaysFuture;
          if (couple == null ||
              !couple.canReadSharedData ||
              !couple.hasRelationshipStartDate) {
            return false;
          }
          return const CoupleDefaultCalendarEventResolver()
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
      final results = await Future.wait([
        for (final check in checks) AsyncValue.guard(() => check),
      ]);
      if (results.any((result) => result.asData?.value == true)) {
        return true;
      }
      for (final result in results) {
        if (result.hasError) {
          Error.throwWithStackTrace(result.error!, result.stackTrace!);
        }
      }
      return false;
    }, retry: (_, _) => null);
