import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/date/app_date_policy.dart';
import '../../../../core/drawing/app_drawing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../couple/application/couple_controller.dart';
import '../../application/couple_calendar_event_editor_service.dart';
import '../../application/couple_calendar_event_realtime_controller.dart';
import '../../data/calendar_quick_event_input.dart';
import '../../data/couple_calendar_event.dart';
import '../../data/couple_calendar_event_repository_contract.dart';
import '../calendar_event_failure_message.dart';

class CalendarQuickEventComposer extends ConsumerStatefulWidget {
  const CalendarQuickEventComposer({super.key, required this.selectedDate});

  static const minHeight = 56.0;

  static double heightFor(BuildContext context) {
    final style = AppTextStyles.homeBodyMedium;
    final textHeight =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) *
        (style.height ?? 1);
    return math.max(minHeight, textHeight + 32);
  }

  final DateTime selectedDate;

  @override
  ConsumerState<CalendarQuickEventComposer> createState() =>
      _CalendarQuickEventComposerState();
}

class _CalendarQuickEventComposerState
    extends ConsumerState<CalendarQuickEventComposer> {
  final _controller = TextEditingController();
  var _eventId = const Uuid().v4();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool withDrawing}) async {
    final couple = ref.read(coupleControllerProvider).asData?.value;
    if (_isSubmitting || couple == null || !couple.canEditSharedData) {
      return;
    }
    late final CalendarQuickEventInput input;
    try {
      input = CalendarQuickEventInput.parse(_controller.text);
    } on FormatException catch (error) {
      _showMessage(error.message);
      return;
    }
    final date = calendarDateOnly(widget.selectedDate);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isSubmitting = true);
    try {
      final bool saved;
      if (withDrawing) {
        saved =
            await context.push<bool>(
              '/calendar/event/new?date=${formatCalendarDate(date)}',
              extra: input,
            ) ==
            true;
      } else {
        final service = ref.read(coupleCalendarEventEditorServiceProvider);
        final revisions = ref.read(
          coupleCalendarEventRevisionProvider.notifier,
        );
        await service.save(
          coupleId: couple.id,
          request: CoupleCalendarEventSaveRequest(
            eventId: _eventId,
            title: input.title,
            eventDate: date,
            repeatRule: CoupleCalendarEventRepeatRule.none,
            memo: null,
            expectedRevision: null,
            removeArtwork: false,
            reminder: input.reminder,
          ),
          drawing: AppDrawingData.empty(),
          drawingChanged: false,
        );
        revisions.advance();
        saved = true;
      }
      if (mounted && saved) {
        _controller.clear();
        _eventId = const Uuid().v4();
        _showMessage('일정을 추가했어요');
      }
    } catch (error) {
      if (mounted) {
        _showMessage(calendarEventSaveFailureMessage(error));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final canEdit =
        ref.watch(coupleControllerProvider).asData?.value?.canEditSharedData ??
        false;
    return Material(
      key: const Key('calendar-quick-event-composer'),
      color: const Color(0xFF202020),
      elevation: 8,
      shadowColor: const Color(0x40000000),
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFF464646))),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: CalendarQuickEventComposer.heightFor(context),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 22, right: 6),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  label: '빠른 일정 입력',
                  child: TextField(
                    key: const Key('calendar-quick-event-input'),
                    controller: _controller,
                    enabled: !_isSubmitting && canEdit,
                    style: AppTextStyles.homeBodyMedium.copyWith(
                      color: const Color(0xFFE0E0E0),
                    ),
                    cursorColor: const Color(0xFFE0E0E0),
                    textInputAction: TextInputAction.done,
                    inputFormatters: [LengthLimitingTextInputFormatter(80)],
                    decoration: const InputDecoration(
                      hintText: '오전 7시 조깅',
                      hintStyle: TextStyle(color: Color(0xFFBEBEBE)),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 16),
                    ),
                    onSubmitted: (_) => _submit(withDrawing: false),
                  ),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) {
                  final enabled =
                      !_isSubmitting && canEdit && value.text.trim().isNotEmpty;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: const Key('calendar-quick-event-draw'),
                        tooltip: '그림을 그려 일정 추가',
                        color: const Color(0xFFD0D0D0),
                        disabledColor: const Color(0xFF777777),
                        onPressed: enabled
                            ? () => _submit(withDrawing: true)
                            : null,
                        icon: const Icon(Icons.draw_outlined, size: 22),
                      ),
                      IconButton(
                        key: const Key('calendar-quick-event-add'),
                        tooltip: '일정 바로 추가',
                        color: const Color(0xFFD0D0D0),
                        disabledColor: const Color(0xFF777777),
                        onPressed: enabled
                            ? () => _submit(withDrawing: false)
                            : null,
                        icon: _isSubmitting
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFD0D0D0),
                                ),
                              )
                            : const Icon(Icons.add, size: 30),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
