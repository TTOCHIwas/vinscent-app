// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/date/app_date_policy.dart';
import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../../core/presentation/widgets/app_action_button.dart';
import '../../../../core/presentation/widgets/app_action_tone.dart';
import '../../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../ai/presentation/widgets/ai_generated_content_indicator.dart';
import '../../../profile/application/profile_controller.dart';
import '../../../questions/data/daily_question.dart';
import '../../../safety/data/safety_report.dart';
import '../../../safety/presentation/safety_report_sheet.dart';
import '../../../story_loops/application/story_loop_detail_provider.dart';
import '../../../story_loops/data/story_loop_detail_state.dart';
import '../../application/couple_calendar_event_provider.dart';
import '../../application/couple_calendar_event_deletion_service.dart';
import '../../application/couple_calendar_event_realtime_controller.dart';
import '../../data/couple_calendar_event.dart';
import '../../data/couple_calendar_event_failure.dart';
import 'calendar_event_detail_list.dart';
import 'calendar_story_loop_detail.dart';

class CalendarSelectedDayDetail extends ConsumerStatefulWidget {
  const CalendarSelectedDayDetail({
    super.key,
    required this.selectedDate,
    required this.today,
    required this.hasDefaultEvent,
    required this.canEdit,
  });

  final DateTime selectedDate;
  final DateTime today;
  final bool hasDefaultEvent;
  final bool canEdit;

  @override
  ConsumerState<CalendarSelectedDayDetail> createState() =>
      _CalendarSelectedDayDetailState();
}

class _CalendarSelectedDayDetailState
    extends ConsumerState<CalendarSelectedDayDetail> {
  final Set<String> _deletingEventIds = {};

  @override
  Widget build(BuildContext context) {
    final selectedDate = calendarDateOnly(widget.selectedDate);
    final currentUserId = ref.watch(
      profileControllerProvider.select(
        (state) =>
            state.maybeWhen(data: (profile) => profile?.id, orElse: () => null),
      ),
    );
    final calendarEvents = ref.watch(
      coupleCalendarEventDateProvider(selectedDate),
    );
    final events =
        calendarEvents.asData?.value
            .where(
              (event) => calendarDateOnly(event.occurrenceDate) == selectedDate,
            )
            .toList(growable: false) ??
        const <CoupleCalendarEvent>[];
    final hasCalendarEntries = events.isNotEmpty || widget.hasDefaultEvent;
    final hasScheduleSection = calendarEvents.hasError || events.isNotEmpty;
    final hasStorySection = !selectedDate.isAfter(
      calendarDateOnly(widget.today),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasScheduleSection)
          _CalendarDetailSection(
            key: const Key('calendar-schedule-section'),
            title: '일정',
            child: calendarEvents.hasError
                ? _CalendarEventLoadFailure(
                    onRetry: () => ref.invalidate(
                      coupleCalendarEventDateProvider(selectedDate),
                    ),
                  )
                : CalendarEventDetailList(
                    events: events,
                    canEdit: widget.canEdit,
                    onEdit: _editEvent,
                    onDelete: _confirmDeleteEvent,
                    currentUserId: currentUserId,
                    onReport: currentUserId == null ? null : _reportEvent,
                  ),
          ),
        if (hasScheduleSection && hasStorySection)
          SizedBox(height: AppPortraitLayout.of(context).isTablet ? 44 : 36),
        if (!hasStorySection) ...[
          if (!hasCalendarEntries) ...[
            const SizedBox(height: 28),
            const _FutureDateMessage(),
          ],
        ] else ...[
          _StoryDetail(
            key: const Key('calendar-story-section'),
            selectedDate: selectedDate,
          ),
        ],
      ],
    );
  }

  void _editEvent(CoupleCalendarEvent event) {
    context.push('/calendar/event/${event.id}');
  }

  Future<void> _reportEvent(CoupleCalendarEvent event) {
    return showSafetyReportSheet(
      context: context,
      target: SafetyReportTarget(
        type: SafetyReportTargetType.calendarEvent,
        id: event.id,
      ),
    );
  }

  Future<void> _confirmDeleteEvent(CoupleCalendarEvent event) async {
    if (_deletingEventIds.contains(event.id)) {
      return;
    }
    final shouldDelete = await showAppConfirmationDialog(
      context: context,
      title: '일정을 삭제할까요?',
      message: event.title,
      confirmLabel: '삭제',
    );
    if (!shouldDelete || !mounted) {
      return;
    }

    setState(() {
      _deletingEventIds.add(event.id);
    });
    try {
      await ref.read(coupleCalendarEventDeletionServiceProvider).delete(event);
      ref
          .read(coupleCalendarEventRealtimeControllerProvider.notifier)
          .refreshReadModels();
      if (mounted) {
        _showMessage('일정을 삭제했어요');
      }
    } catch (error) {
      if (mounted) {
        _showMessage(_deleteFailureMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _deletingEventIds.remove(event.id);
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _deleteFailureMessage(Object error) {
    if (error is CoupleCalendarEventRepositoryException &&
        error.reason == CoupleCalendarEventFailureReason.conflict) {
      return '상대방이 일정을 먼저 수정했어요. 다시 확인해 주세요';
    }
    return '일정을 삭제하지 못했어요';
  }
}

class _CalendarDetailSection extends StatelessWidget {
  const _CalendarDetailSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
  });

  static const _maximumContentWidth = 520.0;

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: AppPortraitLayout.of(context).isTablet
              ? AppPortraitLayout.of(context).calendarDetailWidth
              : _maximumContentWidth,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: AppTextStyles.sectionTitle),
                    ),
                  ),
                  if (trailing case final trailing?) ...[
                    const SizedBox(width: 8),
                    trailing,
                  ],
                ],
              ),
              SizedBox(
                height: AppPortraitLayout.of(context).isTablet ? 24 : 18,
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryDetail extends ConsumerWidget {
  const _StoryDetail({super.key, required this.selectedDate});

  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(
      profileControllerProvider.select(
        (state) => state.maybeWhen(data: (value) => value, orElse: () => null),
      ),
    );
    final detail = ref.watch(storyLoopDetailProvider(selectedDate));
    final storyState = detail.asData?.value;
    final question =
        storyState is LoadedStoryLoopDetailState && !detail.hasError
        ? storyState.detail.question?.question
        : null;
    return _CalendarDetailSection(
      title: '우리 기록',
      trailing: question != null && question.questionSource == QuestionSource.ai
          ? AiGeneratedContentIndicator(
              iconAlignment: AlignmentDirectional.centerStart,
              onReportPressed: () => showSafetyReportSheet(
                context: context,
                target: SafetyReportTarget(
                  type: SafetyReportTargetType.aiQuestion,
                  id: question.dailyQuestionId,
                ),
              ),
            )
          : null,
      child: detail.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: SizedBox.square(
              dimension: 24,
              child: AppLoadingIndicator(radius: 8),
            ),
          ),
        ),
        error: (error, stackTrace) => _StoryDetailLoadFailure(
          onRetry: () => ref.invalidate(storyLoopDetailProvider(selectedDate)),
        ),
        data: (storyLoopState) => CalendarStoryLoopDetail(
          storyLoopState: storyLoopState,
          currentUserId: profile?.id,
          showDateHeader: false,
        ),
      ),
    );
  }
}

class _CalendarEventLoadFailure extends StatelessWidget {
  const _CalendarEventLoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text('일정을 불러오지 못했어요', style: AppTextStyles.homeCharacterLabel),
        ),
        TextButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    );
  }
}

class _StoryDetailLoadFailure extends StatelessWidget {
  const _StoryDetailLoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _StateMessage(title: '기록을 불러오지 못했어요', message: '잠시 후 다시 시도해 주세요'),
        const SizedBox(height: 16),
        AppActionButton(
          key: const Key('calendar-story-detail-retry'),
          label: '다시 시도',
          enabled: true,
          onPressed: onRetry,
          tone: AppActionTone.secondary,
        ),
      ],
    );
  }
}

class _FutureDateMessage extends StatelessWidget {
  const _FutureDateMessage();

  @override
  Widget build(BuildContext context) {
    return const _StateMessage(
      title: '아직 일정이 없어요',
      message: '함께 기억하고 싶은 날을 추가할 수 있어요',
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.homeBodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.homeCharacterLabel.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
