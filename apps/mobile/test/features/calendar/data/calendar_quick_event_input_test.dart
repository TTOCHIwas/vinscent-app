import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/calendar/data/calendar_quick_event_input.dart';

void main() {
  test('uses text without a time as a title with no reminder', () {
    final input = CalendarQuickEventInput.parse('  함께 산책  ');
    expect(input.title, '함께 산책');
    expect(input.reminder.isEnabled, isFalse);
  });

  for (final entry in <String, (String, int, int)>{
    '오전 7시 조깅': ('조깅', 7, 0),
    '오후 3시 30분 영화': ('영화', 15, 30),
    '오후 12시 점심': ('점심', 12, 0),
    '오전 12시 통화': ('통화', 0, 0),
    '19:05 저녁 식사': ('저녁 식사', 19, 5),
    '산책 오후 7시 반': ('산책', 19, 30),
    '오전7시 운동': ('운동', 7, 0),
    '7시 운동': ('운동', 7, 0),
  }.entries) {
    test('extracts the reminder from ${entry.key}', () {
      final input = CalendarQuickEventInput.parse(entry.key);
      expect(input.title, entry.value.$1);
      expect(input.reminder.isEnabled, isTrue);
      expect(input.reminder.offsetDays, 0);
      expect(input.reminder.hour, entry.value.$2);
      expect(input.reminder.minute, entry.value.$3);
    });
  }

  for (final text in [
    '',
    '   ',
    '오전 7시',
    '25시 산책',
    '오전 13시 산책',
    '19:60 산책',
    '7시 8시 산책',
    '가' * 31,
  ]) {
    test('rejects invalid input: $text', () {
      expect(() => CalendarQuickEventInput.parse(text), throwsFormatException);
    });
  }

  test('keeps numbers unrelated to a time in the title', () {
    expect(CalendarQuickEventInput.parse('100일 기념').title, '100일 기념');
    expect(
      CalendarQuickEventInput.parse('제7시리즈 보기').reminder.isEnabled,
      isFalse,
    );
  });

  test('validates title length after removing the time', () {
    expect(CalendarQuickEventInput.parse('오전 7시 ${'가' * 30}').title, '가' * 30);
    expect(
      CalendarQuickEventInput.parse('👨‍👩‍👧‍👦' * 30).title,
      '👨‍👩‍👧‍👦' * 30,
    );
  });
}
