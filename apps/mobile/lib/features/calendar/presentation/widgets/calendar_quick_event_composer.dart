import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/date/app_date_policy.dart';
import '../../../../core/drawing/app_drawing.dart';
import '../../../../core/theme/app_colors.dart';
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
    return _QuickEventGlassSurface(
      key: const Key('calendar-quick-event-composer'),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: CalendarQuickEventComposer.heightFor(context),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 6),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  label: '빠른 일정 입력',
                  child: TextField(
                    key: const Key('calendar-quick-event-input'),
                    controller: _controller,
                    enabled: !_isSubmitting && canEdit,
                    style: AppTextStyles.homeBodyMedium,
                    cursorColor: AppColors.brandAction,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [LengthLimitingTextInputFormatter(80)],
                    decoration: const InputDecoration(
                      hintText: '오전 7시 조깅',
                      hintStyle: TextStyle(color: AppColors.textMuted),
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
                      _QuickEventActionButton(
                        buttonKey: const Key('calendar-quick-event-draw'),
                        tooltip: '그림을 그려 일정 추가',
                        onPressed: enabled
                            ? () => _submit(withDrawing: true)
                            : null,
                        icon: LucideIcons.pencil,
                      ),
                      _QuickEventActionButton(
                        buttonKey: const Key('calendar-quick-event-add'),
                        tooltip: '일정 바로 추가',
                        isPrimary: true,
                        isBusy: _isSubmitting,
                        onPressed: enabled
                            ? () => _submit(withDrawing: false)
                            : null,
                        icon: LucideIcons.plus,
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

class _QuickEventGlassSurface extends StatelessWidget {
  const _QuickEventGlassSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    const radius = BorderRadius.all(Radius.circular(100));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Color(0x12171B24),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          enabled: !highContrast,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: highContrast ? AppColors.white : null,
              gradient: highContrast
                  ? null
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xEFFFFFFF),
                        Color(0xB8FFFFFF),
                        Color(0xD4EEF1F5),
                      ],
                      stops: [0, 0.5, 1],
                    ),
              borderRadius: radius,
              border: Border.all(
                color: highContrast
                    ? AppColors.textMuted
                    : const Color(0xE6FFFFFF),
              ),
            ),
            child: Material(color: Colors.transparent, child: child),
          ),
        ),
      ),
    );
  }
}

class _QuickEventActionButton extends StatelessWidget {
  const _QuickEventActionButton({
    required this.buttonKey,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
    this.isBusy = false,
  });

  final Key buttonKey;
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final highlighted = isPrimary && (onPressed != null || isBusy);
    final color = highlighted
        ? AppColors.white
        : onPressed == null
        ? AppColors.actionDisabledContent
        : AppColors.textMuted;
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(48),
        padding: const EdgeInsets.all(4),
        shape: const CircleBorder(),
        foregroundColor: color,
        disabledForegroundColor: AppColors.actionDisabledContent,
      ),
      icon: Ink(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isPrimary && !highlighted ? const Color(0x0D171717) : null,
          gradient: highlighted
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.brandAction.withValues(alpha: 0.92),
                    AppColors.brandPressed.withValues(alpha: 0.96),
                  ],
                )
              : null,
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child: isBusy
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                : Icon(icon, size: 22, color: color),
          ),
        ),
      ),
    );
  }
}
