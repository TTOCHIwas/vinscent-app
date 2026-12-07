import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../../core/presentation/widgets/record_date_label.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/couple_default_calendar_event_resolver.dart';
import '../../data/public_holiday.dart';

class CalendarDetailDateHeader extends StatelessWidget {
  const CalendarDetailDateHeader({
    super.key,
    required this.date,
    this.defaultEvents = const [],
    this.publicHoliday,
    this.height = baseExtent,
    this.availableWidth,
  });

  static const baseExtent = 76.0;
  static const _horizontalPadding = 20.0;
  static const _verticalPadding = 10.0;
  static const _dateLineGap = RecordDateLabel.lineGap;
  static const _textMetricsTolerance = 2.0;
  static const _sectionGap = 8.0;
  static const _defaultEventRunSpacing = 4.0;
  static const _defaultEventIconSize = 22.0;
  static const _stackedLayoutWidth = 220.0;

  final DateTime date;
  final List<CoupleDefaultCalendarEventOccurrence> defaultEvents;
  final PublicHoliday? publicHoliday;
  final double height;
  final double? availableWidth;

  static double resolveExtent(
    BuildContext context, {
    List<CoupleDefaultCalendarEventOccurrence> defaultEvents = const [],
    PublicHoliday? publicHoliday,
    double? availableWidth,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    final dateContentHeight =
        (textScaler.scale(24) * 1.2) +
        _dateLineGap +
        (textScaler.scale(14) * 1.4) +
        (publicHoliday == null
            ? 0
            : _dateLineGap + (textScaler.scale(14) * 1.4));
    final defaultEventLineHeight = math.max(
      textScaler.scale(20) * 1.4,
      _defaultEventIconSize,
    );
    final defaultEventContentHeight = defaultEvents.isEmpty
        ? 0.0
        : (defaultEventLineHeight * defaultEvents.length) +
              (_defaultEventRunSpacing * (defaultEvents.length - 1));
    final bodyHeight =
        defaultEvents.isNotEmpty &&
            _usesStackedLayout(context, defaultEvents, availableWidth)
        ? dateContentHeight + _sectionGap + defaultEventContentHeight
        : math.max(dateContentHeight, defaultEventContentHeight);
    final contentHeight =
        (_verticalPadding * 2) + bodyHeight + _textMetricsTolerance;
    return math.max(baseExtent, contentHeight.ceilToDouble());
  }

  @override
  Widget build(BuildContext context) {
    final dateBlock = _DateBlock(date: date, publicHoliday: publicHoliday);
    final defaultEventBlock = _DefaultEvents(events: defaultEvents);
    final usesStackedLayout = _usesStackedLayout(
      context,
      defaultEvents,
      availableWidth,
    );

    return SizedBox(
      width: double.infinity,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppPortraitLayout.of(context).isTablet
                ? math.max(
                    0,
                    (constraints.maxWidth -
                            AppPortraitLayout.of(context).calendarDetailWidth) /
                        2,
                  )
                : _horizontalPadding,
            vertical: _verticalPadding,
          ),
          child: usesStackedLayout
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    dateBlock,
                    const SizedBox(height: _sectionGap),
                    Align(
                      alignment: Alignment.centerRight,
                      child: defaultEventBlock,
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    dateBlock,
                    if (defaultEvents.isNotEmpty) ...[
                      const SizedBox(width: 16),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: defaultEventBlock,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  static bool _usesStackedLayout(
    BuildContext context,
    List<CoupleDefaultCalendarEventOccurrence> defaultEvents,
    double? contentWidth,
  ) {
    if (defaultEvents.isEmpty) {
      return false;
    }
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final layout = AppPortraitLayout.of(context);
    final availableWidth =
        contentWidth ??
        (layout.isTablet
            ? layout.calendarDetailWidth
            : MediaQuery.sizeOf(context).width - (_horizontalPadding * 2));
    return availableWidth / math.max(1, textScale) < _stackedLayoutWidth;
  }
}

class _DateBlock extends StatelessWidget {
  const _DateBlock({required this.date, required this.publicHoliday});

  final DateTime date;
  final PublicHoliday? publicHoliday;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RecordDateLabel(date: date),
        if (publicHoliday case final holiday?) ...[
          const SizedBox(height: CalendarDetailDateHeader._dateLineGap),
          Text(
            holiday.label,
            key: const Key('calendar-detail-holiday-label'),
            style: AppTextStyles.homeCharacterLabel.copyWith(
              color: AppColors.calendarHoliday,
              fontSize: 14,
            ),
          ),
        ],
      ],
    );
  }
}

class _DefaultEvents extends StatelessWidget {
  const _DefaultEvents({required this.events});

  final List<CoupleDefaultCalendarEventOccurrence> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const SizedBox.shrink();
    }
    return Wrap(
      key: const Key('calendar-detail-default-event-labels'),
      alignment: WrapAlignment.end,
      spacing: 12,
      runSpacing: CalendarDetailDateHeader._defaultEventRunSpacing,
      children: [for (final event in events) _DefaultEvent(event: event)],
    );
  }
}

class _DefaultEvent extends StatelessWidget {
  const _DefaultEvent({required this.event});

  final CoupleDefaultCalendarEventOccurrence event;

  @override
  Widget build(BuildContext context) {
    final icon = switch (event.kind) {
      CoupleDefaultCalendarEventKind.relationshipAnniversary =>
        LucideIcons.calendarHeart,
      CoupleDefaultCalendarEventKind.birthday => LucideIcons.cakeSlice,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: CalendarDetailDateHeader._defaultEventIconSize,
          color: AppColors.textPrimary,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            event.label,
            style: AppTextStyles.pageTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
