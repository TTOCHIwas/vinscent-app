// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/calendar_cell_preview_mode.dart';
import 'calendar_cell_preview_filter_sheet.dart';

class CalendarCellPreviewFilterButton extends StatelessWidget {
  const CalendarCellPreviewFilterButton({
    super.key,
    required this.selectedMode,
    required this.onSelected,
  });

  final CalendarCellPreviewMode selectedMode;
  final ValueChanged<CalendarCellPreviewMode>? onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 40,
      child: IconButton(
        tooltip: '캘린더 표시',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        onPressed: onSelected == null ? null : () => _openFilterSheet(context),
        icon: Icon(
          Icons.tune_rounded,
          size: 24,
          color: onSelected == null
              ? AppColors.textPlaceholder
              : AppColors.textPrimary,
        ),
      ),
    );
  }

  Future<void> _openFilterSheet(BuildContext context) async {
    final selectMode = onSelected;
    if (selectMode == null) {
      return;
    }
    final mode = await showCalendarCellPreviewFilterSheet(
      context: context,
      selectedMode: selectedMode,
    );

    if (!context.mounted || mode == null || mode == selectedMode) {
      return;
    }
    selectMode(mode);
  }
}
