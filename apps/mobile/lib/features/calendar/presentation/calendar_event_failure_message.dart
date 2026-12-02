import '../data/couple_calendar_event_failure.dart';

String calendarEventSaveFailureMessage(Object error) {
  if (error is! CoupleCalendarEventRepositoryException) {
    return '일정을 저장하지 못했어요';
  }
  return switch (error.reason) {
    CoupleCalendarEventFailureReason.invalidTitle =>
      '제목은 1자 이상 30자 이하로 입력해 주세요',
    CoupleCalendarEventFailureReason.invalidMemo => '메모는 500자 이하로 입력해 주세요',
    CoupleCalendarEventFailureReason.reminderInPast => '지난 일정에는 알림을 설정할 수 없어요',
    CoupleCalendarEventFailureReason.beforeRelationshipStart =>
      '처음 만난 날 이후의 날짜를 선택해 주세요',
    CoupleCalendarEventFailureReason.conflict => '상대방이 일정을 먼저 수정했어요. 다시 열어 주세요',
    CoupleCalendarEventFailureReason.artworkMissing ||
    CoupleCalendarEventFailureReason.storage => '그림을 저장하지 못했어요',
    CoupleCalendarEventFailureReason.requestTimeout =>
      '요청 시간이 초과됐어요. 다시 시도해 주세요',
    _ => '일정을 저장하지 못했어요',
  };
}
