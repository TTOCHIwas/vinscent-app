import 'app_sheet_content.dart';

import 'package:vinscent/core/presentation/widgets/app_glass_bottom_sheet.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_action_button.dart';

Future<TimeOfDay?> showAppTimePickerSheet({
  required BuildContext context,
  required String title,
  required TimeOfDay initialTime,
  String? description,
}) {
  return showAppGlassBottomSheet<TimeOfDay>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => AppTimePickerSheet(
      title: title,
      initialTime: initialTime,
      description: description,
    ),
  );
}

class AppTimePickerSheet extends StatefulWidget {
  const AppTimePickerSheet({
    super.key,
    required this.title,
    required this.initialTime,
    this.description,
  });

  final String title;
  final TimeOfDay initialTime;
  final String? description;

  @override
  State<AppTimePickerSheet> createState() => _AppTimePickerSheetState();
}

class _AppTimePickerSheetState extends State<AppTimePickerSheet> {
  late TimeOfDay _selectedTime;

  @override
  void initState() {
    super.initState();
    _selectedTime = widget.initialTime;
  }

  @override
  Widget build(BuildContext context) {
    return AppSheetContent(
      key: const Key('app-time-picker-sheet'),
      title: Text(widget.title),
      description: widget.description,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 216,
            child: CupertinoDatePicker(
              key: const Key('app-time-picker-wheel'),
              mode: CupertinoDatePickerMode.time,
              initialDateTime: DateTime(
                2000,
                1,
                1,
                _selectedTime.hour,
                _selectedTime.minute,
              ),
              use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
              onDateTimeChanged: (value) {
                _selectedTime = TimeOfDay.fromDateTime(value);
              },
            ),
          ),
          const SizedBox(height: 20),
          AppActionButton(
            key: const Key('app-time-picker-complete'),
            label: '완료',
            enabled: true,
            onPressed: () => Navigator.of(context).pop(_selectedTime),
          ),
        ],
      ),
    );
  }
}
