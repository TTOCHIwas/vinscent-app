import 'package:characters/characters.dart';

import 'couple_calendar_event.dart';

class CalendarQuickEventInput {
  const CalendarQuickEventInput({required this.title, required this.reminder});

  static final _timePattern = RegExp(
    r'(^|\s)(?:(오전|오후|am|pm)\s*)?(\d{1,2})(?:\s*:\s*(\d{1,2})|\s*시(?:\s*(\d{1,2})\s*분|\s*(반))?)(?=\s|$)',
    caseSensitive: false,
  );

  factory CalendarQuickEventInput.parse(String text) {
    final trimmed = text.trim();
    final matches = _timePattern.allMatches(trimmed).toList(growable: false);
    if (matches.length > 1) {
      throw const FormatException('알림 시간은 하나만 입력해 주세요');
    }

    var title = trimmed;
    var reminder = const CoupleCalendarEventReminder.disabled();
    if (matches.isNotEmpty) {
      final match = matches.single;
      final period = match.group(2)?.toLowerCase();
      var hour = int.parse(match.group(3)!);
      final minute = match.group(6) == null
          ? int.parse(match.group(4) ?? match.group(5) ?? '0')
          : 30;
      if (minute > 59 ||
          hour > 23 ||
          (period != null && (hour < 1 || hour > 12))) {
        throw const FormatException('올바른 알림 시간을 입력해 주세요');
      }
      if (period != null) {
        hour = hour % 12 + (period == '오후' || period == 'pm' ? 12 : 0);
      }
      reminder = CoupleCalendarEventReminder(
        isEnabled: true,
        offsetDays: 0,
        hour: hour,
        minute: minute,
      );
      title = trimmed.replaceRange(match.start, match.end, ' ').trim();
    }

    if (title.isEmpty || title.characters.length > 30) {
      throw const FormatException('일정 제목은 1자 이상 30자 이하로 입력해 주세요');
    }
    return CalendarQuickEventInput(title: title, reminder: reminder);
  }

  final String title;
  final CoupleCalendarEventReminder reminder;
}
