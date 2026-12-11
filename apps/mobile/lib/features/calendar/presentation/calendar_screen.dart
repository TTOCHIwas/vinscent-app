import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import '../../../core/presentation/layout/app_landscape_layout.dart';

import '../../../core/date/app_date_policy.dart';
import '../../../core/presentation/widgets/app_horizontal_page_transition.dart';
import '../../../core/presentation/navigation/app_motion.dart';
import '../../../core/presentation/widgets/app_horizontal_swipe_region.dart';
import '../../../core/presentation/widgets/app_initial_reveal.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../couple/application/couple_controller.dart';
import '../../couple/application/couple_current_date_provider.dart';
import '../../couple/data/couple.dart';
import '../../monthly_retrospective/application/monthly_retrospective_controller.dart';
import '../../monthly_retrospective/application/monthly_retrospective_availability_provider.dart';
import '../../monthly_retrospective/presentation/widgets/monthly_retrospective_action.dart';
import '../../shell/presentation/widgets/shell_bottom_bar_visibility_notification.dart';
import '../../shell/presentation/widgets/app_bottom_bar.dart';
import '../application/calendar_date_has_content_provider.dart';
import '../application/calendar_cell_preview_mode_controller.dart';
import '../application/couple_default_calendar_event_resolver.dart';
import '../application/couple_member_birthday_provider.dart';
import '../application/public_holiday_controller.dart';
import '../data/calendar_cell_preview_mode.dart';
import '../data/public_holiday.dart';
import 'calendar_date_navigation.dart';
import 'calendar_motion.dart';
import 'calendar_month_layout_metrics.dart';
import 'calendar_step_scroll_controller.dart';
import 'calendar_step_scroll_physics.dart';
import 'calendar_viewport_motion_controller.dart';
import 'widgets/calendar_adjacent_month_prefetch.dart';
import 'widgets/calendar_cell_preview_filter_button.dart';
import 'widgets/calendar_detail_date_header.dart';
import 'widgets/calendar_responsive_month.dart';
import 'widgets/calendar_selected_day_detail.dart';
import 'widgets/calendar_quick_event_composer.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  static const _dateNavigation = CalendarDateNavigation();
  static const _viewportSnapDuration = AppMotion.stepDuration;
  static const _viewportSnapCurve = AppMotion.curve;

  late final CalendarStepScrollController _scrollController;
  late final CalendarScrollBoundaryController _scrollBoundaryController;
  late final CalendarViewportMotionController _viewportMotionController;
  late DateTime _visibleMonth;
  DateTime? _selectedDate;
  CalendarMonthLayoutMetrics? _layoutMetrics;
  final _viewportStateNotifier = ValueNotifier(CalendarViewportState.standard);
  CalendarViewportState get _viewportState => _viewportStateNotifier.value;
  set _viewportState(CalendarViewportState state) =>
      _viewportStateNotifier.value = state;
  int _dateSelectionGeneration = 0;
  final _quickComposerKey = GlobalKey();
  final _quickComposerFocusNode = FocusNode();
  bool _usesLandscapePanes = false;
  Offset? _layoutOrigin;
  bool _isMeasuringLayoutOrigin = false;
  _CalendarGestureSession? _activeGesture;
  bool _didSetInitialScrollPosition = false;
  bool _isMetricAdjustmentScheduled = false;
  bool _shouldResetViewportAfterRouteChange = false;
  bool _isRouteViewportResetScheduled = false;
  int _gestureGeneration = 0;
  int _calendarPageRevision = 0;
  int _detailPageRevision = 0;
  AppHorizontalPageDirection _calendarPageDirection =
      AppHorizontalPageDirection.next;
  AppHorizontalPageDirection _detailPageDirection =
      AppHorizontalPageDirection.next;

  @override
  void initState() {
    super.initState();
    _viewportMotionController = CalendarViewportMotionController();
    _scrollController = CalendarStepScrollController(
      motionController: _viewportMotionController,
    );
    _scrollBoundaryController = CalendarScrollBoundaryController();
    final today = calendarDateOnly(ref.read(coupleCurrentDateProvider));
    final initialDate = clampCalendarDate(widget.initialDate ?? today);
    _visibleMonth = calendarMonthOnly(initialDate);
    _selectedDate = initialDate;
  }

  @override
  void didUpdateWidget(covariant CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previousDate = oldWidget.initialDate;
    final nextDate = widget.initialDate;
    if (_isSameOptionalDate(previousDate, nextDate)) {
      return;
    }

    final today = calendarDateOnly(ref.read(coupleCurrentDateProvider));
    final targetDate = clampCalendarDate(nextDate ?? today);
    final previousSelectedDate = _selectedDate;
    if (previousSelectedDate != null &&
        isSameCalendarDate(previousSelectedDate, targetDate)) {
      return;
    }
    final direction =
        previousSelectedDate != null &&
            targetDate.isBefore(previousSelectedDate)
        ? AppHorizontalPageDirection.previous
        : AppHorizontalPageDirection.next;
    _calendarPageRevision += 1;
    _calendarPageDirection = direction;
    _detailPageRevision += 1;
    _detailPageDirection = direction;
    _visibleMonth = calendarMonthOnly(targetDate);
    _selectedDate = targetDate;
    _prepareViewportForRouteChange();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _viewportStateNotifier.dispose();
    _quickComposerFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(coupleCurrentDateProvider);
    final couple = ref.watch(coupleControllerProvider);
    final memberBirthdays =
        ref.watch(coupleMemberBirthdayProvider).asData?.value ?? const [];
    final previewMode = ref
        .watch(calendarCellPreviewModeControllerProvider)
        .asData
        ?.value;
    final selectedPreviewMode = previewMode ?? CalendarCellPreviewMode.all;
    final publicHolidays =
        ref.watch(publicHolidayMonthProvider(_visibleMonth)).asData?.value ??
        const <DateTime, PublicHoliday>{};
    final bottomNavigationClearance = math.max(
      MediaQuery.paddingOf(context).bottom,
      ShellFloatingDockScope.bottomOf(context),
    );
    final composerBottomGap = AppBottomBar.bottomGapFor(
      platform: Theme.of(context).platform,
      bottomInset: MediaQuery.viewInsetsOf(context).bottom > 0
          ? 0
          : MediaQuery.viewPaddingOf(context).bottom,
    );

    return couple.when(
      loading: () => const _CenteredLoader(),
      error: (error, stackTrace) => const _CalendarStateMessage(
        title: '커플 정보를 불러오지 못했어요',
        message: '잠시 후 다시 시도해 주세요',
      ),
      data: (couple) {
        if (couple == null ||
            !couple.canReadSharedData ||
            !couple.hasRelationshipStartDate) {
          return const _CalendarStateMessage(
            title: '달력을 볼 수 없어요',
            message: '커플 연결과 시작일 설정을 먼저 완료해 주세요',
          );
        }

        final relationshipStartMonth = calendarMonthOnly(
          couple.relationshipStartDate!,
        );
        final selectedDate = _selectedDate;
        final selectedDefaultEvents = selectedDate == null
            ? const <CoupleDefaultCalendarEventOccurrence>[]
            : const CoupleDefaultCalendarEventResolver().resolve(
                relationshipStartDate: couple.relationshipStartDate!,
                date: selectedDate,
                birthdays: memberBirthdays,
              );
        final selectedPublicHoliday = selectedDate == null
            ? null
            : publicHolidays[calendarDateOnly(selectedDate)];
        final canGoPrevious = _canGoPrevious(relationshipStartMonth);
        final canGoNext = _canGoNext();
        final isRetrospectiveMonth =
            _visibleMonth == DateTime(today.year, today.month - 1);
        final retrospective =
            couple.status == CoupleStatus.active && isRetrospectiveMonth
            ? ref
                  .watch(monthlyRetrospectiveAvailabilityProvider)
                  .when(
                    data: (data) => data,
                    loading: () => null,
                    error: (error, stack) => null,
                  )
            : null;
        final showRetrospective =
            retrospective != null &&
            retrospective.coupleId == couple.id &&
            retrospective.month == _visibleMonth &&
            retrospective.hasRecords &&
            retrospective.availableUntil.isAfter(
              ref.watch(monthlyRetrospectiveClockProvider)(),
            );

        return LayoutBuilder(
          builder: (context, rootConstraints) {
            final view = View.of(context);
            final keyboardInset =
                view.viewInsets.bottom / view.devicePixelRatio;
            final keyboardVisible = keyboardInset > 0;
            final composerClearance =
                couple.canEditSharedData && selectedDate != null
                ? CalendarQuickEventComposer.heightFor(context) + 12
                : 0.0;
            final minimumPaneHeight =
                CalendarMonthLayoutMetrics.standardRowHeight +
                composerClearance;
            final paneSize = Size(
              rootConstraints.maxWidth,
              rootConstraints.maxHeight - 56,
            );
            // Scaffold가 키보드만큼 줄인 높이를 복원해 원래 화면 배치를 판단한다.
            final sizeWithoutKeyboard = Size(
              paneSize.width,
              paneSize.height + keyboardInset,
            );
            final rootLayout = AppLandscapeLayout.of(context);
            if (rootLayout.features.isNotEmpty && !_isMeasuringLayoutOrigin) {
              _isMeasuringLayoutOrigin = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _isMeasuringLayoutOrigin = false;
                if (!mounted || !context.mounted) return;
                final box = context.findRenderObject();
                if (box is RenderBox && box.hasSize) {
                  final origin = box.localToGlobal(Offset.zero);
                  if (_layoutOrigin != origin) {
                    setState(() => _layoutOrigin = origin);
                  }
                }
              });
            }
            final landscapeLayout = AppLandscapeLayout(
              viewport: rootLayout.viewport,
              features: rootLayout.features,
              textScale: rootLayout.textScale,
              origin:
                  (_layoutOrigin ?? rootLayout.origin) + const Offset(0, 56),
            );
            final split =
                landscapeLayout.panes(
                      sizeWithoutKeyboard,
                      minimumHeight:
                          CalendarMonthLayoutMetrics.standardCalendarExtent +
                          composerClearance,
                    ) !=
                    null &&
                landscapeLayout.panes(
                      paneSize,
                      minimumHeight: minimumPaneHeight,
                    ) !=
                    null;
            final content = Column(
              children: [
                _CalendarMonthHeader(
                  visibleMonth: _visibleMonth,
                  canGoPrevious: canGoPrevious,
                  canGoNext: canGoNext,
                  previewMode: selectedPreviewMode,
                  onPreviousPressed: canGoPrevious
                      ? () => _moveSelectedMonth(
                          -1,
                          relationshipStartDate: couple.relationshipStartDate!,
                        )
                      : null,
                  onNextPressed: canGoNext
                      ? () => _moveSelectedMonth(
                          1,
                          relationshipStartDate: couple.relationshipStartDate!,
                        )
                      : null,
                  onAddPressed: couple.canEditSharedData
                      ? () => _addEvent(
                          relationshipStartDate: couple.relationshipStartDate!,
                          today: today,
                        )
                      : null,
                  onRetrospectivePressed: showRetrospective
                      ? () => context.push('/monthly')
                      : null,
                  onPreviewModeSelected: previewMode == null
                      ? null
                      : _selectPreviewMode,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _usesLandscapePanes = split;
                      if (_usesLandscapePanes) {
                        return AppLandscapePanes(
                          origin: landscapeLayout.origin,
                          minimumHeight: minimumPaneHeight,
                          primary: LayoutBuilder(
                            builder: (context, pane) => Column(
                              children: [
                                Expanded(
                                  child: LayoutBuilder(
                                    builder: (context, monthConstraints) =>
                                        CustomScrollView(
                                          key: const Key(
                                            'calendar-landscape-month',
                                          ),
                                          slivers: [
                                            CalendarResponsiveMonth(
                                              fixedMonth: true,
                                              visibleMonth: _visibleMonth,
                                              relationshipStartDate:
                                                  couple.relationshipStartDate!,
                                              selectedDate: _selectedDate,
                                              selectedDefaultEvents:
                                                  selectedDefaultEvents,
                                              publicHolidays: publicHolidays,
                                              memberBirthdays: memberBirthdays,
                                              previewMode: previewMode,
                                              calendarTransitionKey:
                                                  _calendarPageRevision,
                                              calendarTransitionDirection:
                                                  _calendarPageDirection,
                                              detailTransitionKey:
                                                  _detailPageRevision,
                                              detailTransitionDirection:
                                                  _detailPageDirection,
                                              onDatePressed: _handleDatePressed,
                                              metrics:
                                                  CalendarMonthLayoutMetrics.forViewport(
                                                    math.max(
                                                      monthConstraints
                                                          .maxHeight,
                                                      CalendarMonthLayoutMetrics
                                                          .standardCalendarExtent,
                                                    ),
                                                  ),
                                              onSwipeRight: () =>
                                                  _moveSelectedMonth(
                                                    -1,
                                                    relationshipStartDate: couple
                                                        .relationshipStartDate!,
                                                  ),
                                              onSwipeLeft: () =>
                                                  _moveSelectedMonth(
                                                    1,
                                                    relationshipStartDate: couple
                                                        .relationshipStartDate!,
                                                  ),
                                              onDetailSwipeRight: () {},
                                              onDetailSwipeLeft: () {},
                                              detailHeaderExtent: 0,
                                            ),
                                          ],
                                        ),
                                  ),
                                ),
                                if (couple.canEditSharedData &&
                                    selectedDate != null) ...[
                                  const SizedBox(height: 12),
                                  CalendarQuickEventComposer(
                                    key: _quickComposerKey,
                                    selectedDate: selectedDate,
                                    focusNode: _quickComposerFocusNode,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          secondary: LayoutBuilder(
                            builder: (context, pane) => AppHorizontalSwipeRegion(
                              key: const Key(
                                'calendar-landscape-detail-swipe-region',
                              ),
                              onSwipeRight: () => _moveSelectedDate(
                                -1,
                                relationshipStartDate:
                                    couple.relationshipStartDate!,
                              ),
                              onSwipeLeft: () => _moveSelectedDate(
                                1,
                                relationshipStartDate:
                                    couple.relationshipStartDate!,
                              ),
                              child: AppHorizontalPageTransition(
                                key: const Key(
                                  'calendar-landscape-detail-transition',
                                ),
                                transitionKey: _detailPageRevision,
                                direction: _detailPageDirection,
                                duration: calendarHorizontalTransitionDuration,
                                child: SingleChildScrollView(
                                  key: const Key('calendar-landscape-detail'),
                                  padding: EdgeInsets.only(
                                    bottom: math.max(
                                      24,
                                      ShellFloatingDockScope.bottomOf(context),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      if (selectedDate != null)
                                        CalendarDetailDateHeader(
                                          date: selectedDate,
                                          availableWidth: pane.maxWidth - 40,
                                          defaultEvents: selectedDefaultEvents,
                                          publicHoliday: selectedPublicHoliday,
                                          height:
                                              CalendarDetailDateHeader.resolveExtent(
                                                context,
                                                availableWidth:
                                                    pane.maxWidth - 40,
                                                defaultEvents:
                                                    selectedDefaultEvents,
                                                publicHoliday:
                                                    selectedPublicHoliday,
                                              ),
                                        ),
                                      const SizedBox(height: 16),
                                      _CalendarDetail(
                                        selectedDate: selectedDate,
                                        today: today,
                                        hasDefaultEvent:
                                            selectedDefaultEvents.isNotEmpty,
                                        canEdit: couple.canEditSharedData,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          fallback: const SizedBox.shrink(),
                        );
                      }
                      final metrics = CalendarMonthLayoutMetrics.forViewport(
                        constraints.maxHeight,
                        expandedBottomClearance: couple.canEditSharedData
                            ? CalendarQuickEventComposer.heightFor(context) +
                                  composerBottomGap +
                                  8
                            : 0,
                      );
                      final detailHeaderExtent =
                          CalendarDetailDateHeader.resolveExtent(
                            context,
                            defaultEvents: selectedDefaultEvents,
                            publicHoliday: selectedPublicHoliday,
                          );
                      _adoptLayoutMetrics(metrics);
                      _scheduleInitialScrollPosition(metrics);
                      _scheduleRouteViewportReset(metrics);
                      final detailMinHeight = math.max(
                        0.0,
                        constraints.maxHeight -
                            metrics.weeklyExtent -
                            detailHeaderExtent,
                      );

                      return NotificationListener<ScrollNotification>(
                        onNotification: _handleScrollNotification,
                        child: Listener(
                          onPointerCancel: (_) {
                            _activeGesture?.cancelled = true;
                          },
                          child: CustomScrollView(
                            key: const Key('calendar-scroll-view'),
                            controller: _scrollController,
                            physics: CalendarStepScrollPhysics(
                              boundaryController: _scrollBoundaryController,
                              motionController: _viewportMotionController,
                            ),
                            slivers: [
                              CalendarResponsiveMonth(
                                visibleMonth: _visibleMonth,
                                relationshipStartDate:
                                    couple.relationshipStartDate!,
                                selectedDate: _selectedDate,
                                selectedDefaultEvents: selectedDefaultEvents,
                                publicHolidays: publicHolidays,
                                memberBirthdays: memberBirthdays,
                                previewMode: previewMode,
                                calendarTransitionKey: _calendarPageRevision,
                                calendarTransitionDirection:
                                    _calendarPageDirection,
                                detailTransitionKey: _detailPageRevision,
                                detailTransitionDirection: _detailPageDirection,
                                onDatePressed: _handleDatePressed,
                                metrics: metrics,
                                onSwipeRight: () => _moveCalendarPeriod(
                                  -1,
                                  relationshipStartDate:
                                      couple.relationshipStartDate!,
                                ),
                                onSwipeLeft: () => _moveCalendarPeriod(
                                  1,
                                  relationshipStartDate:
                                      couple.relationshipStartDate!,
                                ),
                                onDetailSwipeRight: () => _moveSelectedDate(
                                  -1,
                                  relationshipStartDate:
                                      couple.relationshipStartDate!,
                                ),
                                onDetailSwipeLeft: () => _moveSelectedDate(
                                  1,
                                  relationshipStartDate:
                                      couple.relationshipStartDate!,
                                ),
                                detailHeaderExtent: detailHeaderExtent,
                              ),
                              SliverToBoxAdapter(
                                child: AppHorizontalSwipeRegion(
                                  key: const Key(
                                    'calendar-detail-swipe-region',
                                  ),
                                  onSwipeRight: () => _moveSelectedDate(
                                    -1,
                                    relationshipStartDate:
                                        couple.relationshipStartDate!,
                                  ),
                                  onSwipeLeft: () => _moveSelectedDate(
                                    1,
                                    relationshipStartDate:
                                        couple.relationshipStartDate!,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: detailMinHeight,
                                    ),
                                    child: Padding(
                                      key: const Key('calendar-detail-padding'),
                                      padding: EdgeInsets.fromLTRB(
                                        20,
                                        16,
                                        20,
                                        40 + bottomNavigationClearance,
                                      ),
                                      child: AppHorizontalPageTransition(
                                        key: const Key(
                                          'calendar-detail-content-transition',
                                        ),
                                        transitionKey: _detailPageRevision,
                                        direction: _detailPageDirection,
                                        duration:
                                            calendarHorizontalTransitionDuration,
                                        child: _CalendarDetail(
                                          selectedDate: _selectedDate,
                                          today: today,
                                          hasDefaultEvent:
                                              selectedDefaultEvents.isNotEmpty,
                                          canEdit: couple.canEditSharedData,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (previewMode != null)
                  CalendarAdjacentMonthPrefetch(
                    visibleMonth: _visibleMonth,
                    relationshipStartDate: couple.relationshipStartDate!,
                    previewMode: previewMode,
                  ),
              ],
            );
            final presentation = AppInitialReveal(
              key: const Key('calendar-initial-reveal'),
              duration: calendarInitialRevealDuration,
              curve: calendarContentRevealCurve,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  content,
                  if (couple.canEditSharedData &&
                      selectedDate != null &&
                      !split)
                    Positioned(
                      left: 18,
                      right: 18 + ShellFloatingDockScope.trailingOf(context),
                      bottom: composerBottomGap,
                      child: ValueListenableBuilder<CalendarViewportState>(
                        valueListenable: _viewportStateNotifier,
                        child: CalendarQuickEventComposer(
                          key: _quickComposerKey,
                          selectedDate: selectedDate,
                          focusNode: _quickComposerFocusNode,
                        ),
                        builder: (context, state, child) => ListenableBuilder(
                          listenable: _quickComposerFocusNode,
                          child: child,
                          builder: (context, child) {
                            final visible =
                                state == CalendarViewportState.expanded ||
                                (keyboardVisible &&
                                    _quickComposerFocusNode.hasFocus);
                            return Visibility(
                              visible: visible,
                              maintainState: true,
                              child: ExcludeFocus(
                                excluding: !visible,
                                child: child!,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            );
            if (rootLayout.isLandscape &&
                rootLayout.features.isNotEmpty &&
                !split) {
              return DisplayFeatureSubScreen(
                anchorPoint: rootLayout.safeRegion(rootLayout.viewport).center,
                child: presentation,
              );
            }
            return presentation;
          },
        );
      },
    );
  }

  bool _canGoPrevious(DateTime relationshipStartMonth) {
    return _visibleMonth.isAfter(relationshipStartMonth);
  }

  bool _canGoNext() {
    return _visibleMonth.isBefore(
      calendarMonthOnly(appCalendarLastSupportedDate),
    );
  }

  void _handleDatePressed(DateTime date) {
    if (!_isCurrentRoute) return;
    final selectedDate = calendarDateOnly(date);
    final selectionGeneration = ++_dateSelectionGeneration;
    final wasExpanded = _viewportState == CalendarViewportState.expanded;
    FocusManager.instance.primaryFocus?.unfocus();
    final previousDate = _selectedDate;
    if (previousDate != selectedDate) {
      _selectDate(
        selectedDate,
        direction: previousDate != null && selectedDate.isBefore(previousDate)
            ? AppHorizontalPageDirection.previous
            : AppHorizontalPageDirection.next,
        animateCalendar: !isSameCalendarMonth(selectedDate, _visibleMonth),
        animateDetail: true,
      );
    }
    if (_usesLandscapePanes) return;
    if (wasExpanded) {
      unawaited(
        _openExpandedDateIfHasContent(selectedDate, selectionGeneration),
      );
    } else {
      unawaited(_openSelectedDateDetail());
    }
  }

  Future<void> _openExpandedDateIfHasContent(
    DateTime date,
    int selectionGeneration,
  ) async {
    final gestureGeneration = _gestureGeneration;
    final provider = calendarDateHasContentProvider(date);
    final subscription = ref.listenManual(provider, (_, _) {});
    bool isCurrentSelection() =>
        mounted &&
        _isCurrentRoute &&
        selectionGeneration == _dateSelectionGeneration &&
        gestureGeneration == _gestureGeneration &&
        _selectedDate == date &&
        _viewportState == CalendarViewportState.expanded;
    try {
      final hasContent = await ref.read(provider.future);
      if (!mounted) return;
      if (hasContent && isCurrentSelection()) {
        await _openSelectedDateDetail();
      }
    } catch (_) {
      if (mounted && isCurrentSelection()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('기록과 일정을 확인하지 못했어요. 날짜를 다시 눌러 주세요')),
        );
      }
    } finally {
      subscription.close();
    }
  }

  Future<void> _openSelectedDateDetail() async {
    if (_usesLandscapePanes) return;
    final metrics = _layoutMetrics;
    if (metrics == null || !_scrollController.hasClients) {
      return;
    }

    final generation = ++_gestureGeneration;
    _activeGesture = null;
    _shouldResetViewportAfterRouteChange = false;
    _viewportState = CalendarViewportState.weekly;
    _clearCalendarGesture();
    _notifyBottomBarVisibility(false);

    final target = metrics.weeklyScrollOffset.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    try {
      if ((target - _scrollController.offset).abs() > 0.5) {
        await _animateViewportTo(target);
      }
    } finally {
      if (generation == _gestureGeneration) {
        _clearCalendarGesture();
      }
    }
  }

  void _moveCalendarPeriod(
    int offset, {
    required DateTime relationshipStartDate,
  }) {
    if (_viewportState == CalendarViewportState.weekly) {
      _moveSelectedWeek(offset, relationshipStartDate: relationshipStartDate);
      return;
    }
    _moveSelectedMonth(offset, relationshipStartDate: relationshipStartDate);
  }

  void _moveSelectedMonth(
    int monthOffset, {
    required DateTime relationshipStartDate,
  }) {
    final selectedDate = _selectedDate;
    if (selectedDate == null) {
      return;
    }
    final targetDate = _dateNavigation.moveByMonth(
      selectedDate: selectedDate,
      monthOffset: monthOffset,
      relationshipStartDate: relationshipStartDate,
    );
    if (targetDate != null) {
      _selectDate(
        targetDate,
        direction: _directionForOffset(monthOffset),
        animateCalendar: true,
        animateDetail: true,
      );
    }
  }

  void _moveSelectedWeek(
    int weekOffset, {
    required DateTime relationshipStartDate,
  }) {
    final selectedDate = _selectedDate;
    if (selectedDate == null) {
      return;
    }
    final targetDate = _dateNavigation.moveByWeek(
      selectedDate: selectedDate,
      weekOffset: weekOffset,
      relationshipStartDate: relationshipStartDate,
    );
    if (targetDate != null) {
      _selectDate(
        targetDate,
        direction: _directionForOffset(weekOffset),
        animateCalendar: true,
        animateDetail: true,
      );
    }
  }

  void _moveSelectedDate(
    int dayOffset, {
    required DateTime relationshipStartDate,
  }) {
    final selectedDate = _selectedDate;
    if (selectedDate == null) {
      return;
    }

    final targetDate = _dateNavigation.moveByDay(
      selectedDate: selectedDate,
      dayOffset: dayOffset,
      relationshipStartDate: relationshipStartDate,
    );
    if (targetDate != null) {
      _selectDate(
        targetDate,
        direction: _directionForOffset(dayOffset),
        animateCalendar: !isSameCalendarMonth(targetDate, selectedDate),
        animateDetail: true,
      );
    }
  }

  void _selectDate(
    DateTime date, {
    required AppHorizontalPageDirection direction,
    required bool animateCalendar,
    required bool animateDetail,
  }) {
    if (!_isCurrentRoute) return;
    setState(() {
      if (animateCalendar) {
        _calendarPageRevision += 1;
        _calendarPageDirection = direction;
      }
      if (animateDetail) {
        _detailPageRevision += 1;
        _detailPageDirection = direction;
      }
      _selectedDate = date;
      _visibleMonth = calendarMonthOnly(date);
    });
    _replaceCalendarRoute(date);
  }

  void _replaceCalendarRoute(DateTime date) {
    final formattedDate = formatCalendarDate(date);
    final router = GoRouter.of(context);
    final currentUri = GoRouterState.of(context).uri;
    if (currentUri.queryParameters['date'] == formattedDate) {
      return;
    }
    router.replace(
      currentUri
          .replace(
            queryParameters: {
              ...currentUri.queryParameters,
              'date': formattedDate,
            },
          )
          .toString(),
    );
  }

  bool get _isCurrentRoute =>
      GoRouter.of(context)
          .routerDelegate
          .currentConfiguration
          .lastOrNull
          ?.matchedLocation ==
      GoRouterState.of(context).matchedLocation;

  void _addEvent({
    required DateTime relationshipStartDate,
    required DateTime today,
  }) {
    final selectedDate = _selectedDate;
    final initialDate =
        selectedDate != null &&
            !selectedDate.isBefore(calendarDateOnly(relationshipStartDate))
        ? selectedDate
        : calendarDateOnly(today);
    context.push('/calendar/event/new?date=${formatCalendarDate(initialDate)}');
  }

  Future<void> _selectPreviewMode(CalendarCellPreviewMode mode) async {
    try {
      await ref.read(calendarCellPreviewModeControllerProvider.future);
      if (!mounted) {
        return;
      }
      await ref
          .read(calendarCellPreviewModeControllerProvider.notifier)
          .selectMode(mode);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('캘린더 표시 설정을 저장하지 못했어요')));
    }
  }

  void _adoptLayoutMetrics(CalendarMonthLayoutMetrics metrics) {
    final previous = _layoutMetrics;
    if (previous == null) {
      _layoutMetrics = metrics;
      return;
    }
    if ((previous.expandedExtent - metrics.expandedExtent).abs() <= 0.5 &&
        (previous.standardExtent - metrics.standardExtent).abs() <= 0.5) {
      return;
    }

    final previousOffset = _scrollController.hasClients
        ? _scrollController.offset
        : previous.offsetFor(_viewportState);
    final detailOffset = math.max(
      0.0,
      previousOffset - previous.weeklyScrollOffset,
    );
    _layoutMetrics = metrics;
    if (!_didSetInitialScrollPosition || _isMetricAdjustmentScheduled) {
      return;
    }

    _isMetricAdjustmentScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isMetricAdjustmentScheduled = false;
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      final target = detailOffset > 0.5
          ? metrics.weeklyScrollOffset + detailOffset
          : metrics.offsetFor(_viewportState);
      _scrollController.jumpTo(
        target.clamp(0.0, _scrollController.position.maxScrollExtent),
      );
    });
  }

  void _scheduleInitialScrollPosition(CalendarMonthLayoutMetrics metrics) {
    if (_didSetInitialScrollPosition) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _didSetInitialScrollPosition ||
          !_scrollController.hasClients) {
        return;
      }
      _didSetInitialScrollPosition = true;
      _scrollController.jumpTo(
        math.min(
          metrics.standardScrollOffset,
          _scrollController.position.maxScrollExtent,
        ),
      );
    });
  }

  void _prepareViewportForRouteChange() {
    _gestureGeneration += 1;
    _activeGesture = null;
    _viewportState = CalendarViewportState.standard;
    _shouldResetViewportAfterRouteChange = true;
    _clearCalendarGesture();
  }

  void _scheduleRouteViewportReset(CalendarMonthLayoutMetrics metrics) {
    if (!_shouldResetViewportAfterRouteChange ||
        _isRouteViewportResetScheduled) {
      return;
    }

    _isRouteViewportResetScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isRouteViewportResetScheduled = false;
      if (!mounted || !_scrollController.hasClients) {
        return;
      }

      _shouldResetViewportAfterRouteChange = false;
      final target = metrics.standardScrollOffset.clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.jumpTo(target);
      _notifyBottomBarVisibility(false);
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0 || !_scrollController.hasClients) {
      return false;
    }

    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _beginCalendarGesture();
    } else if (notification is ScrollEndNotification) {
      final gesture = _activeGesture;
      if (gesture != null) {
        _activeGesture = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && gesture.generation == _gestureGeneration) {
            unawaited(_completeCalendarGesture(gesture));
          }
        });
      }
    }

    return false;
  }

  void _beginCalendarGesture() {
    final metrics = _layoutMetrics;
    if (metrics == null || !_scrollController.hasClients) {
      return;
    }

    final generation = ++_gestureGeneration;
    final offset = _scrollController.offset;
    final boundary = metrics.gestureBoundary(
      state: _viewportState,
      scrollOffset: offset,
      maxScrollExtent: _scrollController.position.maxScrollExtent,
    );
    _scrollBoundaryController.boundary = boundary;
    _viewportMotionController.begin(
      startState: _viewportState,
      startedInDetail: boundary.startedInDetail,
    );
    _activeGesture = _CalendarGestureSession(
      generation: generation,
      startState: _viewportState,
      startOffset: offset,
      boundary: boundary,
    );
  }

  Future<void> _completeCalendarGesture(_CalendarGestureSession gesture) async {
    final metrics = _layoutMetrics;
    if (gesture.generation != _gestureGeneration) {
      return;
    }
    if (metrics == null || !_scrollController.hasClients) {
      _clearCalendarGesture();
      return;
    }

    final currentOffset = _viewportMotionController.isViewportTransition
        ? gesture.startOffset +
              _viewportMotionController.effectiveScrollDisplacement
        : _scrollController.offset;
    final decision =
        gesture.cancelled && _viewportMotionController.isViewportTransition
        ? CalendarViewportSnap(
            state: gesture.startState,
            offset: gesture.startOffset,
          )
        : metrics.resolveSnap(
            startState: gesture.startState,
            startOffset: gesture.startOffset,
            currentOffset: currentOffset,
            startedInDetail: gesture.boundary.startedInDetail,
          );
    if (decision == null) {
      _clearCalendarGesture();
      return;
    }

    if (_viewportState != decision.state) {
      _viewportState = decision.state;
      _notifyBottomBarVisibility(
        decision.state == CalendarViewportState.expanded,
      );
    }
    final target = decision.offset.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    try {
      if ((target - _scrollController.offset).abs() > 0.5) {
        await _animateViewportTo(target);
      }
    } finally {
      if (gesture.generation == _gestureGeneration) {
        _clearCalendarGesture();
      }
    }
  }

  void _clearCalendarGesture() {
    _scrollBoundaryController.clear();
    _viewportMotionController.clear();
  }

  void _notifyBottomBarVisibility(bool isHidden) {
    ShellBottomBarVisibilityNotification(
      isHidden: isHidden,
      location: GoRouter.maybeOf(context) == null
          ? '/calendar'
          : GoRouterState.of(context).uri.path,
    ).dispatch(context);
  }

  Future<void> _animateViewportTo(double offset) async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(offset);
      return;
    }
    await _scrollController.animateTo(
      offset,
      duration: _viewportSnapDuration,
      curve: _viewportSnapCurve,
    );
  }
}

class _CalendarGestureSession {
  _CalendarGestureSession({
    required this.generation,
    required this.startState,
    required this.startOffset,
    required this.boundary,
  });

  final int generation;
  final CalendarViewportState startState;
  final double startOffset;
  final CalendarScrollBoundary boundary;
  bool cancelled = false;
}

class _CalendarMonthHeader extends StatelessWidget {
  const _CalendarMonthHeader({
    required this.visibleMonth,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.previewMode,
    required this.onPreviousPressed,
    required this.onNextPressed,
    required this.onAddPressed,
    required this.onRetrospectivePressed,
    required this.onPreviewModeSelected,
  });

  final DateTime visibleMonth;
  final bool canGoPrevious;
  final bool canGoNext;
  final CalendarCellPreviewMode previewMode;
  final VoidCallback? onPreviousPressed;
  final VoidCallback? onNextPressed;
  final VoidCallback? onAddPressed;
  final VoidCallback? onRetrospectivePressed;
  final ValueChanged<CalendarCellPreviewMode>? onPreviewModeSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final buttonSize = constraints.maxWidth < 380 ? 32.0 : 40.0;
          final edgePadding = constraints.maxWidth < 380 ? 8.0 : 12.0;
          final sideWidth = math.max(
            40.0,
            buttonSize +
                (onRetrospectivePressed == null
                    ? 0
                    : MonthlyRetrospectiveAction.dimension),
          );
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: edgePadding),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: CalendarCellPreviewFilterButton(
                    key: const Key('calendar-cell-preview-filter'),
                    selectedMode: previewMode,
                    onSelected: onPreviewModeSelected,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: sideWidth),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _MonthIconButton(
                        key: const Key('calendar-previous-month'),
                        icon: Icons.chevron_left,
                        semanticLabel: '이전 달',
                        dimension: buttonSize,
                        onPressed: canGoPrevious ? onPreviousPressed : null,
                      ),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _formatMonth(visibleMonth),
                            maxLines: 1,
                            style: AppTextStyles.pageTitle,
                          ),
                        ),
                      ),
                      _MonthIconButton(
                        key: const Key('calendar-next-month'),
                        icon: Icons.chevron_right,
                        semanticLabel: '다음 달',
                        dimension: buttonSize,
                        onPressed: canGoNext ? onNextPressed : null,
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onRetrospectivePressed != null)
                        MonthlyRetrospectiveAction(
                          key: const Key('calendar-monthly-retrospective'),
                          onPressed: onRetrospectivePressed,
                        ),
                      _MonthIconButton(
                        key: const Key('calendar-add-event'),
                        icon: Icons.add,
                        semanticLabel: '일정 추가',
                        onPressed: onAddPressed,
                        dimension: buttonSize,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MonthIconButton extends StatelessWidget {
  const _MonthIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.dimension = 40,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox.square(
          dimension: dimension,
          child: Icon(
            icon,
            size: 24,
            color: enabled ? AppColors.textPrimary : AppColors.textPlaceholder,
          ),
        ),
      ),
    );
  }
}

class _CalendarDetail extends StatelessWidget {
  const _CalendarDetail({
    required this.selectedDate,
    required this.today,
    required this.hasDefaultEvent,
    required this.canEdit,
  });

  final DateTime? selectedDate;
  final DateTime today;
  final bool hasDefaultEvent;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final selected = selectedDate;
    if (selected == null) {
      return const _CalendarStateMessage(
        title: '날짜를 선택해 주세요',
        message: '질문 기록과 함께 일정을 확인할 수 있어요',
      );
    }

    return CalendarSelectedDayDetail(
      key: ValueKey('calendar-selected-detail-${formatCalendarDate(selected)}'),
      selectedDate: selected,
      today: today,
      hasDefaultEvent: hasDefaultEvent,
      canEdit: canEdit,
    );
  }
}

class _CenteredLoader extends StatelessWidget {
  const _CenteredLoader();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox.square(
        dimension: 24,
        child: AppLoadingIndicator(radius: 8),
      ),
    );
  }
}

class _CalendarStateMessage extends StatelessWidget {
  const _CalendarStateMessage({required this.title, required this.message});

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

String _formatMonth(DateTime date) {
  return '${date.year}년 ${_twoDigits(date.month)}월';
}

String _twoDigits(int value) {
  return value.toString().padLeft(2, '0');
}

bool _isSameOptionalDate(DateTime? left, DateTime? right) {
  if (left == null || right == null) {
    return left == right;
  }
  return isSameCalendarDate(left, right);
}

AppHorizontalPageDirection _directionForOffset(int offset) {
  return offset < 0
      ? AppHorizontalPageDirection.previous
      : AppHorizontalPageDirection.next;
}
