import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vinscent/app/router.dart';
import 'package:vinscent/core/date/today_controller.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/auth/application/auth_controller.dart';
import 'package:vinscent/features/auth/application/auth_status.dart';
import 'package:vinscent/features/calendar/application/calendar_cell_preview_mode_controller.dart';
import 'package:vinscent/features/calendar/application/couple_member_birthday_provider.dart';
import 'package:vinscent/features/calendar/application/public_holiday_controller.dart';
import 'package:vinscent/features/calendar/data/calendar_cell_preview_mode.dart';
import 'package:vinscent/features/calendar/data/couple_calendar_event.dart';
import 'package:vinscent/features/calendar/data/couple_calendar_event_repository.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/profile/application/profile_controller.dart';
import 'package:vinscent/features/profile/data/user_profile.dart';
import 'package:vinscent/features/questions/application/daily_question_detail_provider.dart';
import 'package:vinscent/features/recordings/application/couple_recording_overview_controller.dart';
import 'package:vinscent/features/safety/application/ugc_safety_policy_controller.dart';
import 'package:vinscent/features/shell/application/app_attention_summary.dart';
import 'package:vinscent/features/story_loops/application/today_story_card_stacks_provider.dart';
import 'package:vinscent/features/story_loops/data/story_loop_read_repository.dart';
import 'package:vinscent/features/story_loops/data/today_story_card_stacks.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_preview.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_item.dart';
import 'package:vinscent/features/story_loops/presentation/story_card_editor_page_builder.dart';

import 'couple_fixtures.dart';
import 'safety_fixtures.dart';
import 'story_loop_fixtures.dart';

Widget navigationMotionTestApp({
  WidgetBuilder? cameraBuilder,
  bool withCards = false,
}) {
  final date = DateTime(2026, 12, 6);
  final couple = activeCouple(currentDate: date);
  final card = sampleDetailCard(authorUserId: 'user-id')
      .copyWith(previewUrl: 'https://motion.invalid/card.png');
  final preview = samplePreviewCard(authorUserId: 'user-id')
      .copyWith(previewUrl: 'https://motion.invalid/card.png');
  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWithBuild(
        (ref, notifier) => AuthStatus.authenticated,
      ),
      profileControllerProvider.overrideWithBuild(
        (ref, notifier) async => UserProfile(
          id: 'user-id',
          displayName: '단짠',
          birthDate: DateTime(2000),
          onboardingCompletedAt: DateTime(2026),
          createdAt: DateTime(2026),
          updatedAt: date,
        ),
      ),
      ugcSafetyPolicyControllerProvider.overrideWithBuild(
        (ref, notifier) async => acceptedUgcSafetyPolicyStatus(),
      ),
      coupleControllerProvider.overrideWithBuild(
        (ref, notifier) async => couple,
      ),
      todayControllerProvider.overrideWithBuild((ref, notifier) => date),
      appAttentionSummaryProvider.overrideWithValue(
        const AppAttentionSummary(
          hasHomeAttention: false,
          hasCalendarAttention: false,
          hasAiAttention: false,
        ),
      ),
      storyLoopReadRepositoryProvider.overrideWithValue(
        FakeStoryLoopReadRepository(
          details: withCards
              ? {
                  for (var day = 1; day <= 14; day++)
                    DateTime(2026, 12, day): sampleStoryLoopDetail(
                      coupleDate: DateTime(2026, 12, day),
                      cards: [card],
                      cardCount: 1,
                    ),
                }
              : {},
          monthSummaries: withCards
              ? {
                  DateTime(2026, 12): [
                    for (var day = 1; day <= 14; day++)
                      sampleMonthSummaryDay(
                        coupleDate: DateTime(2026, 12, day),
                        cards: [preview],
                      ),
                  ],
                }
              : {},
        ),
      ),
      todayStoryCardStacksProvider.overrideWith(
        (ref) async => TodayStoryCardStacks(
          coupleId: couple.id,
          coupleDate: date,
          accessMode: couple.accessMode,
          canCreateCard: true,
          stacks: withCards
              ? [
                  StoryCardStackPreview(
                    authorUserId: 'user-id',
                    latestCard: preview,
                    latestCardIsFeatured: false,
                    cardCount: 1,
                    isMine: true,
                  ),
                ]
              : const [],
        ),
      ),
      if (withCards)
        storyCardStackProvider.overrideWith(
          (ref, request) async => [
            StoryCardStackItem(
              position: 1,
              card: card,
              isFeatured: false,
              canDelete: false,
              canFeature: false,
              isRead: true,
            ),
          ],
        ),
      todayDailyQuestionProvider.overrideWith((ref) async => null),
      coupleRecordingOverviewControllerProvider.overrideWithBuild(
        (ref, notifier) async => null,
      ),
      calendarCellPreviewModeControllerProvider.overrideWithBuild(
        (ref, notifier) async => CalendarCellPreviewMode.all,
      ),
      coupleMemberBirthdayProvider.overrideWith((ref) async => const []),
      publicHolidayMonthProvider.overrideWith((ref, month) async => {}),
      coupleCalendarEventRepositoryProvider.overrideWithValue(
        MotionCalendarRepository(),
      ),
      if (cameraBuilder != null)
        storyCardEditorPageBuilderProvider.overrideWithValue(cameraBuilder),
    ],
    child: const NavigationMotionTestApp(),
  );
}

class NavigationMotionTestApp extends ConsumerWidget {
  const NavigationMotionTestApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    theme: AppTheme.light,
    routerConfig: ref.watch(appRouterProvider),
  );
}

class MotionCalendarRepository implements CoupleCalendarEventRepository {
  @override
  Future<List<CoupleCalendarEvent>> fetchOccurrences({
    required DateTime startDate,
    required DateTime endDate,
  }) async => [];
  @override
  Future<CoupleCalendarEvent?> fetchEvent(String eventId) async => null;
  @override
  Future<Uint8List> fetchArtworkDrawingData(String drawingDataPath) async =>
      Uint8List(0);
  @override
  Future<void> deleteEvent({
    required String eventId,
    required int expectedRevision,
  }) async {}
  @override
  Future<CoupleCalendarEvent> saveEvent({
    required String coupleId,
    required CoupleCalendarEventSaveRequest request,
    Uint8List? previewBytes,
    Uint8List? drawingDataBytes,
  }) async => CoupleCalendarEvent(
    id: request.eventId,
    coupleId: coupleId,
    title: request.title,
    eventDate: request.eventDate,
    occurrenceDate: request.eventDate,
    repeatRule: request.repeatRule,
    memo: request.memo,
    revision: 1,
    createdByUserId: 'user-id',
    updatedByUserId: 'user-id',
    createdAt: DateTime(2026, 12, 6),
    updatedAt: DateTime(2026, 12, 6),
    reminder: request.reminder,
  );
}
