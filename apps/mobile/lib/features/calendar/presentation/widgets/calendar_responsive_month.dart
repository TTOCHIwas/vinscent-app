// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/date/app_date_policy.dart';
import '../../../../core/presentation/widgets/app_horizontal_page_transition.dart';
import '../../../../core/presentation/widgets/app_horizontal_swipe_region.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../story_loops/application/story_loop_month_summary_provider.dart';
import '../../../story_loops/data/story_loop_month_summary_day.dart';
import '../../../couple/application/couple_current_date_provider.dart';
import '../../application/couple_default_calendar_event_resolver.dart';
import '../../application/couple_calendar_event_provider.dart';
import '../../data/calendar_cell_preview_mode.dart';
import '../../data/couple_calendar_event.dart';
import '../../data/couple_member_birthday.dart';
import '../../data/public_holiday.dart';
import '../calendar_motion.dart';
import '../calendar_month_layout_metrics.dart';
import 'calendar_detail_date_header.dart';
import 'calendar_week_alignment.dart';
import 'calendar_month_story_cell.dart';

class CalendarResponsiveMonth extends ConsumerWidget {
  const CalendarResponsiveMonth({
    super.key,
    required this.visibleMonth,
    required this.relationshipStartDate,
    required this.selectedDate,
    required this.selectedDefaultEvents,
    required this.publicHolidays,
    required this.memberBirthdays,
    required this.calendarTransitionKey,
    required this.calendarTransitionDirection,
    required this.detailTransitionKey,
    required this.detailTransitionDirection,
    required this.onDatePressed,
    required this.metrics,
    required this.onSwipeRight,
    required this.onSwipeLeft,
    required this.onDetailSwipeRight,
    required this.onDetailSwipeLeft,
    required this.detailHeaderExtent,
    this.fixedMonth = false,
    required this.previewMode,
  });

  final DateTime visibleMonth;
  final DateTime relationshipStartDate;
  final DateTime? selectedDate;
  final List<CoupleDefaultCalendarEventOccurrence> selectedDefaultEvents;
  final Map<DateTime, PublicHoliday> publicHolidays;
  final List<CoupleMemberBirthday> memberBirthdays;
  final Object calendarTransitionKey;
  final AppHorizontalPageDirection calendarTransitionDirection;
  final Object detailTransitionKey;
  final AppHorizontalPageDirection detailTransitionDirection;
  final ValueChanged<DateTime> onDatePressed;
  final CalendarMonthLayoutMetrics metrics;
  final VoidCallback onSwipeRight;
  final VoidCallback onSwipeLeft;
  final VoidCallback onDetailSwipeRight;
  final VoidCallback onDetailSwipeLeft;
  final double detailHeaderExtent;
  final CalendarCellPreviewMode? previewMode;
  final bool fixedMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentDate = ref.watch(coupleCurrentDateProvider);
    final days = _calendarDays(visibleMonth);
    final summaryByDate = previewMode?.includesCards == true
        ? ref
                  .watch(storyLoopMonthSummaryByDateProvider(visibleMonth))
                  .asData
                  ?.value ??
              const <DateTime, StoryLoopMonthSummaryDay>{}
        : const <DateTime, StoryLoopMonthSummaryDay>{};
    final eventsByDate = previewMode?.includesEvents == true
        ? ref
                  .watch(coupleCalendarEventsByDateProvider(visibleMonth))
                  .asData
                  ?.value ??
              const <DateTime, List<CoupleCalendarEvent>>{}
        : const <DateTime, List<CoupleCalendarEvent>>{};
    final defaultEventLabels = <DateTime, String>{};
    const defaultEventResolver = CoupleDefaultCalendarEventResolver();
    for (final date in days) {
      final occurrences = defaultEventResolver.resolve(
        relationshipStartDate: relationshipStartDate,
        date: date,
        birthdays: memberBirthdays,
      );
      if (occurrences.isNotEmpty) {
        defaultEventLabels[calendarDateOnly(date)] = occurrences.first.label;
      }
    }

    return SliverPersistentHeader(
      pinned: true,
      delegate: _CalendarMonthDelegate(
        fixedMonth: fixedMonth,
        visibleMonth: visibleMonth,
        days: days,
        relationshipStartDate: relationshipStartDate,
        selectedDate: selectedDate,
        selectedDefaultEvents: selectedDefaultEvents,
        publicHolidays: publicHolidays,
        calendarTransitionKey: calendarTransitionKey,
        calendarTransitionDirection: calendarTransitionDirection,
        detailTransitionKey: detailTransitionKey,
        detailTransitionDirection: detailTransitionDirection,
        summaryByDate: summaryByDate,
        eventsByDate: eventsByDate,
        defaultEventLabels: defaultEventLabels,
        currentDate: currentDate,
        onDatePressed: onDatePressed,
        metrics: metrics,
        onSwipeRight: onSwipeRight,
        onSwipeLeft: onSwipeLeft,
        onDetailSwipeRight: onDetailSwipeRight,
        onDetailSwipeLeft: onDetailSwipeLeft,
        detailHeaderExtent: detailHeaderExtent,
      ),
    );
  }
}

class _CalendarMonthDelegate extends SliverPersistentHeaderDelegate {
  _CalendarMonthDelegate({
    required this.visibleMonth,
    required this.days,
    required this.relationshipStartDate,
    required this.selectedDate,
    required this.selectedDefaultEvents,
    required this.publicHolidays,
    required this.calendarTransitionKey,
    required this.calendarTransitionDirection,
    required this.detailTransitionKey,
    required this.detailTransitionDirection,
    required this.summaryByDate,
    required this.eventsByDate,
    required this.defaultEventLabels,
    required this.currentDate,
    required this.onDatePressed,
    required this.metrics,
    required this.onSwipeRight,
    required this.onSwipeLeft,
    required this.onDetailSwipeRight,
    required this.onDetailSwipeLeft,
    required this.detailHeaderExtent,
    required this.fixedMonth,
  });

  static const _weekdayLabels = ['일', '월', '화', '수', '목', '금', '토'];
  static const _topPadding = 8.0;
  static const _weekdayHeight = 20.0;
  static const _weekdayGridGap = 8.0;
  static const _columnGap = 4.0;

  final DateTime visibleMonth;
  final List<DateTime> days;
  final DateTime relationshipStartDate;
  final DateTime? selectedDate;
  final List<CoupleDefaultCalendarEventOccurrence> selectedDefaultEvents;
  final Map<DateTime, PublicHoliday> publicHolidays;
  final Object calendarTransitionKey;
  final AppHorizontalPageDirection calendarTransitionDirection;
  final Object detailTransitionKey;
  final AppHorizontalPageDirection detailTransitionDirection;
  final Map<DateTime, StoryLoopMonthSummaryDay> summaryByDate;
  final Map<DateTime, List<CoupleCalendarEvent>> eventsByDate;
  final Map<DateTime, String> defaultEventLabels;
  final DateTime currentDate;
  final ValueChanged<DateTime> onDatePressed;
  final CalendarMonthLayoutMetrics metrics;
  final bool fixedMonth;
  final VoidCallback onSwipeRight;
  final VoidCallback onSwipeLeft;
  final VoidCallback onDetailSwipeRight;
  final VoidCallback onDetailSwipeLeft;
  final double detailHeaderExtent;

  @override
  double get maxExtent => metrics.expandedExtent + detailHeaderExtent;

  @override
  double get minExtent =>
      fixedMonth ? maxExtent : metrics.weeklyExtent + detailHeaderExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final values = metrics.resolve(fixedMonth ? 0 : shrinkOffset);
    final selectedRow = _selectedRow(days);
    final rowPitch = values.rowHeight + values.rowGap;
    final currentExtent = (maxExtent - shrinkOffset).clamp(
      minExtent,
      maxExtent,
    );
    final calendarExtent = currentExtent - detailHeaderExtent;

    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          SizedBox(
            height: calendarExtent,
            child: AppHorizontalSwipeRegion(
              key: const Key('calendar-month-swipe-region'),
              onSwipeRight: onSwipeRight,
              onSwipeLeft: onSwipeLeft,
              child: _buildMonthSurface(
                values: values,
                days: days,
                rowPitch: rowPitch,
                selectedRow: selectedRow,
              ),
            ),
          ),
          SizedBox(
            height: detailHeaderExtent,
            child: AppHorizontalSwipeRegion(
              key: const Key('calendar-detail-date-swipe-region'),
              onSwipeRight: onDetailSwipeRight,
              onSwipeLeft: onDetailSwipeLeft,
              child: AppHorizontalPageTransition(
                key: const Key('calendar-detail-header-transition'),
                transitionKey: detailTransitionKey,
                direction: detailTransitionDirection,
                duration: calendarHorizontalTransitionDuration,
                child: selectedDate == null
                    ? const SizedBox.expand()
                    : CalendarDetailDateHeader(
                        date: selectedDate!,
                        defaultEvents: selectedDefaultEvents,
                        publicHoliday:
                            publicHolidays[calendarDateOnly(selectedDate!)],
                        height: detailHeaderExtent,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSurface({
    required CalendarMonthLayoutValues values,
    required List<DateTime> days,
    required double rowPitch,
    required int selectedRow,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = _cellWidth(
          constraints.maxWidth,
          values.horizontalPadding,
        );
        final previewCacheExtent = _cellWidth(
          constraints.maxWidth,
          metrics.resolve(0).horizontalPadding,
        );
        final gridTop = _topPadding + _weekdayHeight + _weekdayGridGap;

        return ClipRect(
          child: Stack(
            children: [
              for (var index = 0; index < DateTime.daysPerWeek; index++)
                Positioned(
                  left:
                      values.horizontalPadding +
                      (index * (cellWidth + _columnGap)),
                  top: _topPadding,
                  width: cellWidth,
                  height: _weekdayHeight,
                  child: _WeekdayCell(
                    label: _weekdayLabels[index],
                    isHoliday: index == 0,
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: gridTop,
                bottom: 0,
                child: AppHorizontalPageTransition(
                  key: const Key('calendar-date-grid-transition'),
                  transitionKey: calendarTransitionKey,
                  direction: calendarTransitionDirection,
                  duration: calendarHorizontalTransitionDuration,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minHeight:
                          ((days.length / DateTime.daysPerWeek).ceil() *
                          rowPitch),
                      maxHeight:
                          ((days.length / DateTime.daysPerWeek).ceil() *
                          rowPitch),
                      child: CalendarWeekAlignment(
                        key: ValueKey(calendarTransitionKey),
                        row: selectedRow.toDouble(),
                        rowPitch: rowPitch,
                        collapseProgress: values.collapseProgress,
                        reducedMotion: MediaQuery.disableAnimationsOf(context),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (var index = 0; index < days.length; index++)
                              Positioned(
                                left:
                                    values.horizontalPadding +
                                    ((index % DateTime.daysPerWeek) *
                                        (cellWidth + _columnGap)),
                                top:
                                    ((index ~/ DateTime.daysPerWeek) *
                                    rowPitch),
                                width: cellWidth,
                                height: values.rowHeight,
                                child: _DateCell(
                                  date: days[index],
                                  isCurrentMonth: isSameCalendarMonth(
                                    days[index],
                                    visibleMonth,
                                  ),
                                  isEnabled: _isEnabled(days[index]),
                                  isSelected:
                                      selectedDate != null &&
                                      isSameCalendarDate(
                                        days[index],
                                        selectedDate!,
                                      ),
                                  isToday:
                                      isSameCalendarMonth(
                                        days[index],
                                        visibleMonth,
                                      ) &&
                                      _isEnabled(days[index]) &&
                                      isSameCalendarDate(
                                        days[index],
                                        currentDate,
                                      ),
                                  summary:
                                      summaryByDate[calendarDateOnly(
                                        days[index],
                                      )],
                                  events:
                                      eventsByDate[calendarDateOnly(
                                        days[index],
                                      )] ??
                                      const [],
                                  defaultEventLabel:
                                      defaultEventLabels[calendarDateOnly(
                                        days[index],
                                      )],
                                  publicHoliday:
                                      publicHolidays[calendarDateOnly(
                                        days[index],
                                      )],
                                  expandedContentProgress:
                                      values.expandedContentProgress,
                                  previewCacheExtent: previewCacheExtent,
                                  onPressed: () => onDatePressed(days[index]),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  double _cellWidth(double width, double horizontalPadding) {
    const columns = DateTime.daysPerWeek;
    return (width - horizontalPadding * 2 - _columnGap * (columns - 1)) /
        columns;
  }

  int _selectedRow(List<DateTime> days) {
    final selected = selectedDate;
    if (selected != null && isSameCalendarMonth(selected, visibleMonth)) {
      final index = days.indexWhere(
        (date) => isSameCalendarDate(date, selected),
      );
      if (index >= 0) {
        return index ~/ DateTime.daysPerWeek;
      }
    }

    final monthStartIndex = days.indexWhere(
      (date) => isSameCalendarDate(date, calendarMonthOnly(visibleMonth)),
    );
    return monthStartIndex < 0 ? 0 : monthStartIndex ~/ DateTime.daysPerWeek;
  }

  bool _isEnabled(DateTime date) {
    if (!isSameCalendarMonth(date, visibleMonth)) {
      return false;
    }
    return !calendarDateOnly(date)
        .isBefore(calendarDateOnly(relationshipStartDate));
  }

  @override
  bool shouldRebuild(covariant _CalendarMonthDelegate oldDelegate) {
    return fixedMonth != oldDelegate.fixedMonth ||
        visibleMonth != oldDelegate.visibleMonth ||
        relationshipStartDate != oldDelegate.relationshipStartDate ||
        selectedDate != oldDelegate.selectedDate ||
        !_sameDefaultEvents(
          selectedDefaultEvents,
          oldDelegate.selectedDefaultEvents,
        ) ||
        summaryByDate != oldDelegate.summaryByDate ||
        eventsByDate != oldDelegate.eventsByDate ||
        !_sameStringMap(defaultEventLabels, oldDelegate.defaultEventLabels) ||
        publicHolidays != oldDelegate.publicHolidays ||
        currentDate != oldDelegate.currentDate ||
        metrics.expandedExtent != oldDelegate.metrics.expandedExtent ||
        metrics.standardExtent != oldDelegate.metrics.standardExtent ||
        metrics.expandedBottomClearance !=
            oldDelegate.metrics.expandedBottomClearance ||
        detailHeaderExtent != oldDelegate.detailHeaderExtent ||
        calendarTransitionKey != oldDelegate.calendarTransitionKey ||
        calendarTransitionDirection !=
            oldDelegate.calendarTransitionDirection ||
        detailTransitionKey != oldDelegate.detailTransitionKey ||
        detailTransitionDirection != oldDelegate.detailTransitionDirection;
  }
}

bool _sameStringMap(Map<DateTime, String> left, Map<DateTime, String> right) {
  if (left.length != right.length) {
    return false;
  }
  for (final entry in left.entries) {
    if (right[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

bool _sameDefaultEvents(
  List<CoupleDefaultCalendarEventOccurrence> left,
  List<CoupleDefaultCalendarEventOccurrence> right,
) {
  if (left.length != right.length) {
    return false;
  }
  for (var index = 0; index < left.length; index++) {
    final leftEvent = left[index];
    final rightEvent = right[index];
    if (leftEvent.kind != rightEvent.kind ||
        leftEvent.label != rightEvent.label ||
        leftEvent.date != rightEvent.date) {
      return false;
    }
  }
  return true;
}

class _WeekdayCell extends StatelessWidget {
  const _WeekdayCell({required this.label, required this.isHoliday});

  final String label;
  final bool isHoliday;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        label,
        style: AppTypography.applyToStyle(
          AppTextStyles.homeCharacterLabel.copyWith(
            color: isHoliday
                ? AppColors.calendarHoliday
                : const Color(0xFF8C8C8C),
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    required this.date,
    required this.isCurrentMonth,
    required this.isEnabled,
    required this.isSelected,
    required this.isToday,
    required this.summary,
    required this.events,
    required this.defaultEventLabel,
    required this.publicHoliday,
    required this.expandedContentProgress,
    required this.previewCacheExtent,
    required this.onPressed,
  });

  final DateTime date;
  final bool isCurrentMonth;
  final bool isEnabled;
  final bool isSelected;
  final bool isToday;
  final StoryLoopMonthSummaryDay? summary;
  final List<CoupleCalendarEvent> events;
  final String? defaultEventLabel;
  final PublicHoliday? publicHoliday;
  final double expandedContentProgress;
  final double previewCacheExtent;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: isEnabled,
      selected: isSelected,
      label: [
        '${date.day}일',
        if (isToday) '오늘',
        ?defaultEventLabel,
        if (publicHoliday != null) publicHoliday!.label,
        if (events.isNotEmpty) '일정 ${events.length}개',
        if ((summary?.cardCount ?? 0) > 0) '카드 ${summary!.cardCount}개',
      ].join(', '),
      child: InkWell(
        onTap: isEnabled ? onPressed : null,
        borderRadius: BorderRadius.circular(4),
        child: CalendarMonthStoryCell(
          date: date,
          textColor: _textColor,
          isSelected: isSelected,
          isToday: isToday,
          summary: isCurrentMonth ? summary : null,
          events: isCurrentMonth ? events : const [],
          defaultEventLabel: isCurrentMonth ? defaultEventLabel : null,
          expandedContentProgress: expandedContentProgress,
          previewCacheExtent: previewCacheExtent,
        ),
      ),
    );
  }

  Color get _textColor {
    if (!isCurrentMonth || !isEnabled) {
      return const Color(0xFFC7C7C7);
    }
    if (date.weekday == DateTime.sunday || publicHoliday != null) {
      return AppColors.calendarHoliday;
    }
    return const Color(0xFF171717);
  }
}

List<DateTime> _calendarDays(DateTime visibleMonth) {
  final firstDay = calendarMonthOnly(visibleMonth);
  final sundayOffset = firstDay.weekday % DateTime.daysPerWeek;
  final startDate = firstDay.subtract(Duration(days: sundayOffset));
  return [
    for (var index = 0; index < 42; index++)
      startDate.add(Duration(days: index)),
  ];
}
