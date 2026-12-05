import '../../../../core/presentation/widgets/app_sheet_content.dart';

import 'package:vinscent/core/presentation/widgets/app_glass_bottom_sheet.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../calendar/data/device_calendar_gateway.dart';

Future<DeviceCalendarDescriptor?> showDeviceCalendarSelectionSheet({
  required BuildContext context,
  required List<DeviceCalendarDescriptor> calendars,
}) {
  return showAppGlassBottomSheet<DeviceCalendarDescriptor>(
    context: context,
    useRootNavigator: true,
    builder: (context) => AppSheetContent(
      title: const Text('연결할 캘린더'),
      scrollable: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: calendars.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.settingsDivider),
              itemBuilder: (context, index) {
                final calendar = calendars[index];
                return ListTile(
                  key: ValueKey('device-calendar-${calendar.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(calendar.name, style: AppTextStyles.homeBody),
                  subtitle: calendar.accountName == null
                      ? null
                      : Text(
                          calendar.accountName!,
                          style: AppTextStyles.homeCharacterLabel.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                  trailing: calendar.isPrimary
                      ? const Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.textMuted,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(calendar),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
