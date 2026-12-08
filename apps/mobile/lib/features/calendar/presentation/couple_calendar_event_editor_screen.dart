// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/date/app_date_policy.dart';
import '../../../core/drawing/app_drawing.dart';
import '../../../core/drawing/app_drawing_controller.dart';
import '../../../core/presentation/navigation/app_motion.dart';
import '../../../core/presentation/navigation/app_task_sheet_page.dart';
import '../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/presentation/widgets/app_page_header.dart';
import '../../../core/presentation/widgets/app_page_layout.dart';
import '../../../core/presentation/widgets/app_time_picker_sheet.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_colors.dart';
import '../../couple/application/couple_controller.dart';
import '../application/couple_calendar_event_editor_service.dart';
import '../application/couple_calendar_event_realtime_controller.dart';
import '../data/couple_calendar_event.dart';
import '../data/calendar_quick_event_input.dart';
import '../data/couple_calendar_event_repository.dart';
import 'calendar_event_failure_message.dart';
import 'widgets/calendar_event_date_picker_sheet.dart';
import 'widgets/calendar_event_reminder_offset_sheet.dart';
import 'widgets/couple_calendar_event_basic_form.dart';
import 'widgets/couple_calendar_event_extras_form.dart';

class CoupleCalendarEventEditorScreen extends ConsumerStatefulWidget {
  const CoupleCalendarEventEditorScreen.create({
    super.key,
    required this.initialDate,
    this.quickInput,
  }) : eventId = null;

  const CoupleCalendarEventEditorScreen.edit({
    super.key,
    required String this.eventId,
  }) : initialDate = null,
       quickInput = null;

  final String? eventId;
  final DateTime? initialDate;
  final CalendarQuickEventInput? quickInput;

  bool get isCreating => eventId == null;

  @override
  ConsumerState<CoupleCalendarEventEditorScreen> createState() =>
      _CoupleCalendarEventEditorScreenState();
}

class _CoupleCalendarEventEditorScreenState
    extends ConsumerState<CoupleCalendarEventEditorScreen> {
  static const _titleMaxLength = 30;

  late final TextEditingController _titleController;
  late final TextEditingController _memoController;
  late final AppDrawingController _drawingController;
  late final String _eventId;
  late DateTime _selectedDate;
  CoupleCalendarEventRepeatRule _repeatRule =
      CoupleCalendarEventRepeatRule.none;
  CoupleCalendarEventReminder _reminder =
      const CoupleCalendarEventReminder.disabled();
  _CalendarEventEditorStep _step = _CalendarEventEditorStep.basic;
  CalendarEventExtrasMode _extrasMode = CalendarEventExtrasMode.drawing;
  CoupleCalendarEvent? _existingEvent;
  List<AppDrawingStroke> _originalStrokes = const [];
  bool _isLoading = false;
  bool _loadFailed = false;
  bool _isSaving = false;
  bool _isConfirmingClose = false;
  bool _movingForward = true;
  late Record _originalSnapshot;

  @override
  void initState() {
    super.initState();
    _eventId = widget.eventId ?? const Uuid().v4();
    _selectedDate = calendarDateOnly(widget.initialDate ?? DateTime.now());
    _titleController = TextEditingController(text: widget.quickInput?.title)
      ..addListener(_handleChanged);
    if (widget.quickInput case final input?) {
      _reminder = input.reminder;
      _step = _CalendarEventEditorStep.extras;
    }
    _memoController = TextEditingController()..addListener(_handleChanged);
    _drawingController = AppDrawingController()..addListener(_handleChanged);
    _originalSnapshot = _snapshot;
    if (!widget.isCreating) {
      _isLoading = true;
      Future<void>.microtask(_loadEvent);
    }
  }

  @override
  void dispose() {
    _titleController
      ..removeListener(_handleChanged)
      ..dispose();
    _memoController
      ..removeListener(_handleChanged)
      ..dispose();
    _drawingController
      ..removeListener(_handleChanged)
      ..dispose();
    super.dispose();
  }

  bool get _isDrawingChanged {
    return !listEquals(_drawingController.strokes, _originalStrokes);
  }

  Record get _snapshot => (
    title: _titleController.text.trim(),
    memo: _memoController.text.trim(),
    date: _selectedDate,
    repeat: _repeatRule,
    reminder: (
      _reminder.isEnabled,
      _reminder.offsetDays,
      _reminder.hour,
      _reminder.minute,
    ),
  );

  bool get _hasUnsavedChanges =>
      _snapshot != _originalSnapshot ||
      _isDrawingChanged ||
      _drawingController.isDrawing;

  bool get _isRootStep =>
      widget.quickInput != null || _step == _CalendarEventEditorStep.basic;

  bool get _canSave {
    final titleLength = _titleController.text.trim().characters.length;
    return !_isLoading &&
        !_loadFailed &&
        !_isSaving &&
        !_drawingController.isDrawing &&
        titleLength >= 1 &&
        titleLength <= _titleMaxLength;
  }

  bool get _canEdit {
    final couple = ref
        .read(coupleControllerProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);
    return couple?.canEditSharedData ?? false;
  }

  void _handleChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadEvent() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadFailed = false;
      });
    }
    try {
      final data = await ref
          .read(coupleCalendarEventEditorServiceProvider)
          .load(_eventId);
      if (!mounted) {
        return;
      }
      if (data == null) {
        throw StateError('Calendar event not found.');
      }

      final event = data.event;
      _titleController.text = event.title;
      _memoController.text = event.memo ?? '';
      _drawingController.replaceStrokes(data.drawing.strokes);
      setState(() {
        _existingEvent = event;
        _selectedDate = event.eventDate;
        _repeatRule = event.repeatRule;
        _reminder = event.reminder;
        _originalStrokes = _drawingController.strokes;
        _originalSnapshot = _snapshot;
        _loadFailed = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadFailed = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _save() async {
    final couple = ref
        .read(coupleControllerProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);
    if (!_canSave || !_canEdit || couple == null) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await ref
          .read(coupleCalendarEventEditorServiceProvider)
          .save(
            coupleId: couple.id,
            request: CoupleCalendarEventSaveRequest(
              eventId: _eventId,
              title: _titleController.text.trim(),
              eventDate: _selectedDate,
              repeatRule: _repeatRule,
              memo: _memoController.text.trim().isEmpty
                  ? null
                  : _memoController.text.trim(),
              expectedRevision: _existingEvent?.revision,
              removeArtwork: false,
              reminder:
                  widget.quickInput == null &&
                      _isReminderUnavailable(
                        calendarDateOnly(couple.effectiveCurrentDate),
                      )
                  ? const CoupleCalendarEventReminder.disabled()
                  : _reminder,
            ),
            drawing: _drawingController.drawingData,
            drawingChanged: _isDrawingChanged,
          );
      ref
          .read(coupleCalendarEventRealtimeControllerProvider.notifier)
          .refreshReadModels();
      if (mounted) {
        _close(saved: true);
      }
    } catch (error) {
      if (mounted) {
        _showMessage(calendarEventSaveFailureMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final couple = ref.watch(coupleControllerProvider).asData?.value;
    final canEdit = couple?.canEditSharedData ?? false;
    final today = calendarDateOnly(
      couple?.effectiveCurrentDate ?? DateTime.now(),
    );
    final relationshipStartDate = calendarDateOnly(
      couple?.relationshipStartDate ?? today,
    );
    final isReminderUnavailable = _isReminderUnavailable(today);

    return PopScope(
      canPop: !_isSaving && _isRootStep && !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (_isSaving) return;
        if (!didPop) {
          final route = ModalRoute.of(context);
          if (route is AppTaskSheetRoute && route.isDismissRequest) {
            _requestClose();
          } else {
            _handleBackPressed();
          }
        }
      },
      child: AppPageLayout(
        bodyPadding: EdgeInsets.zero,
        header: AppPageHeader(
          adaptToLandscape: false,
          title: _step == _CalendarEventEditorStep.basic
              ? widget.isCreating
                    ? '일정 추가'
                    : '일정 수정'
              : '',
          leading: _isRootStep && ModalRoute.of(context) is AppTaskSheetRoute
              ? IconButton(
                  key: const Key('calendar-event-close'),
                  tooltip: '닫기',
                  onPressed: _isSaving ? null : _handleBackPressed,
                  icon: const Icon(Icons.close_rounded),
                )
              : null,
          onBackPressed:
              _isRootStep && ModalRoute.of(context) is AppTaskSheetRoute
              ? null
              : _handleBackPressed,
          action: _step == _CalendarEventEditorStep.basic
              ? IconButton(
                  key: const Key('calendar-event-next'),
                  tooltip: '다음',
                  onPressed: _canSave && canEdit ? _showExtrasStep : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                )
              : IconButton(
                  key: const Key('calendar-event-save'),
                  tooltip: '일정 저장',
                  color: AppColors.brandAction,
                  onPressed: _canSave && canEdit ? _save : null,
                  icon: _isSaving
                      ? const AppLoadingIndicator(radius: 8)
                      : const Icon(Icons.check_rounded),
                ),
        ),
        child: _isLoading
            ? const Center(child: AppLoadingIndicator(radius: 8))
            : _loadFailed
            ? _LoadFailure(onRetry: _loadEvent)
            : AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppMotion.stepDuration,
                switchInCurve: AppMotion.curve,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final offsetAnimation = Tween<Offset>(
                    begin: Offset(
                      (child.key == ValueKey(_step) ? 1 : -1) *
                          (_movingForward ? 0.05 : -0.05),
                      0,
                    ),
                    end: Offset.zero,
                  ).animate(animation);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: offsetAnimation,
                      child: child,
                    ),
                  );
                },
                child: _step == _CalendarEventEditorStep.basic
                    ? Padding(
                        key: ValueKey(_step),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                        child: CoupleCalendarEventBasicForm(
                          titleController: _titleController,
                          selectedDate: _selectedDate,
                          repeatRule: _repeatRule,
                          reminder: _reminder,
                          canEdit: canEdit,
                          isSaving: _isSaving,
                          isReminderUnavailable: isReminderUnavailable,
                          onDatePressed: () =>
                              _pickDate(relationshipStartDate, today),
                          onRepeatRuleChanged: (value) {
                            setState(() {
                              _repeatRule = value;
                            });
                          },
                          onReminderEnabledChanged: (value) {
                            setState(() {
                              _reminder = CoupleCalendarEventReminder(
                                isEnabled: value,
                                offsetDays: _reminder.offsetDays,
                                hour: _reminder.hour,
                                minute: _reminder.minute,
                              );
                            });
                          },
                          onReminderOffsetPressed: _pickReminderOffset,
                          onReminderTimePressed: _pickReminderTime,
                        ),
                      )
                    : CoupleCalendarEventExtrasForm(
                        key: ValueKey(_step),
                        showHeader: false,
                        onBackPressed: _handleBackPressed,
                        onSavePressed: _canSave && canEdit ? _save : null,
                        memoController: _memoController,
                        drawingController: _drawingController,
                        mode: _extrasMode,
                        canEdit: canEdit,
                        isSaving: _isSaving,
                        onModeChanged: (mode) {
                          setState(() {
                            _extrasMode = mode;
                          });
                        },
                        onClearDrawing: _confirmClearDrawing,
                      ),
              ),
      ),
    );
  }

  void _showExtrasStep() {
    if (!_canSave) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _movingForward = true;
      _step = _CalendarEventEditorStep.extras;
    });
  }

  void _showBasicStep() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _movingForward = false;
      _step = _CalendarEventEditorStep.basic;
    });
  }

  void _handleBackPressed() {
    if (_isSaving) return;
    if (widget.quickInput != null) {
      _requestClose();
      return;
    }
    if (_step == _CalendarEventEditorStep.extras) {
      _showBasicStep();
      return;
    }
    _requestClose();
  }

  Future<void> _requestClose() async {
    if (_isSaving || _isConfirmingClose) return;
    if (_hasUnsavedChanges) {
      _isConfirmingClose = true;
      final discard = await showAppConfirmationDialog(
        context: context,
        title: '작성 중인 일정을 나갈까요?',
        message: '저장하지 않은 내용은 사라져요.',
        confirmLabel: '나가기',
        cancelLabel: '계속 작성',
      );
      _isConfirmingClose = false;
      if (!mounted || !discard) return;
    }
    if (mounted) _close();
  }

  Future<void> _pickDate(DateTime relationshipStartDate, DateTime today) async {
    final selected = await showCalendarEventDatePickerSheet(
      context: context,
      initialDate: _selectedDate.isBefore(relationshipStartDate)
          ? relationshipStartDate
          : _selectedDate,
      minDate: relationshipStartDate,
      maxDate: appCalendarLastSupportedDate,
    );
    if (selected != null && mounted) {
      setState(() {
        _selectedDate = calendarDateOnly(selected);
        if (_isReminderUnavailable(today)) {
          _reminder = const CoupleCalendarEventReminder.disabled();
        }
      });
    }
  }

  Future<void> _pickReminderOffset() async {
    final selected = await showCalendarEventReminderOffsetSheet(
      context: context,
      selectedOffsetDays: _reminder.offsetDays,
    );
    if (selected != null && mounted) {
      setState(() {
        _reminder = CoupleCalendarEventReminder(
          isEnabled: true,
          offsetDays: selected,
          hour: _reminder.hour,
          minute: _reminder.minute,
        );
      });
    }
  }

  Future<void> _pickReminderTime() async {
    final selected = await showAppTimePickerSheet(
      context: context,
      title: '알림 시간',
      initialTime: TimeOfDay(hour: _reminder.hour, minute: _reminder.minute),
    );
    if (selected != null && mounted) {
      setState(() {
        _reminder = CoupleCalendarEventReminder(
          isEnabled: true,
          offsetDays: _reminder.offsetDays,
          hour: selected.hour,
          minute: selected.minute,
        );
      });
    }
  }

  Future<void> _confirmClearDrawing() async {
    if (!_drawingController.canClear) {
      return;
    }
    final shouldClear = await showAppConfirmationDialog(
      context: context,
      title: '그림을 모두 지울까요?',
      confirmLabel: '삭제',
    );
    if (shouldClear) {
      _drawingController.clear();
    }
  }

  void _close({bool saved = false}) {
    final route = ModalRoute.of(context);
    if (route is AppTaskSheetRoute<bool>) {
      route.finish(saved);
      return;
    }
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go('/calendar');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _isReminderUnavailable(DateTime currentDate) {
    return _repeatRule == CoupleCalendarEventRepeatRule.none &&
        _selectedDate.isBefore(currentDate);
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('일정을 불러오지 못했어요', style: AppTextStyles.homeBodyMedium),
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('다시 시도')),
        ],
      ),
    );
  }
}

enum _CalendarEventEditorStep { basic, extras }
