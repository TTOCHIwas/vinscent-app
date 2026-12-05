import '../../../../core/presentation/widgets/app_sheet_content.dart';

import 'package:vinscent/core/presentation/widgets/app_glass_bottom_sheet.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

enum CalendarEventAction { edit, report, delete }

Future<CalendarEventAction?> showCalendarEventActionSheet({
  required BuildContext context,
  required String eventId,
  bool showReport = false,
}) {
  return showAppGlassBottomSheet<CalendarEventAction>(
    context: context,
    useRootNavigator: true,
    builder: (context) =>
        CalendarEventActionSheet(eventId: eventId, showReport: showReport),
  );
}

class CalendarEventActionSheet extends StatelessWidget {
  const CalendarEventActionSheet({
    super.key,
    required this.eventId,
    this.showReport = false,
  });

  final String eventId;
  final bool showReport;

  @override
  Widget build(BuildContext context) {
    return AppSheetContent(
      key: ValueKey('calendar-event-action-sheet-$eventId'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ActionRow(
            actionKey: ValueKey('calendar-event-action-edit-$eventId'),
            icon: Icons.edit_outlined,
            label: '수정',
            onPressed: () =>
                Navigator.of(context).pop(CalendarEventAction.edit),
          ),
          if (showReport) ...[
            const SizedBox(height: 4),
            _ActionRow(
              actionKey: ValueKey('calendar-event-action-report-$eventId'),
              icon: Icons.flag_outlined,
              label: '신고',
              onPressed: () =>
                  Navigator.of(context).pop(CalendarEventAction.report),
            ),
          ],
          const SizedBox(height: 4),
          _ActionRow(
            actionKey: ValueKey('calendar-event-action-delete-$eventId'),
            icon: Icons.delete_outline_rounded,
            label: '삭제',
            color: Theme.of(context).colorScheme.error,
            onPressed: () =>
                Navigator.of(context).pop(CalendarEventAction.delete),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.actionKey,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final Key actionKey;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = color ?? AppColors.textPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: actionKey,
        onTap: onPressed,
        splashColor: AppColors.settingsPressed,
        highlightColor: AppColors.settingsPressed,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(icon, size: 22, color: foregroundColor),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.homeBodyMedium.copyWith(
                    color: foregroundColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }
}
