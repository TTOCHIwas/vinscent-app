# 홈 편지 배포와 공지 발행

앱에 홈 편지 지원을 처음 배포한 뒤에는 서버에서 제목과 본문을 지정해 공지를 발행한다.
기존 앱 버전에는 편지 화면이 없다. 이 기능은 활성 커플에게 제공하는 서비스 공지용이다.
발행 이후 새로 연결된 커플에게는 이전 공지를 소급 발송하지 않는다.

## 최초 배포

1. [기존 푸시 설정](../push-notification-setup.md)에 따라 `send-app-notification`과
   `dispatch-scheduled-notifications`를 함께 갱신한다. 두 함수 모두 공통 푸시 모듈을 사용한다.
2. 아래 마이그레이션을 순서대로 적용한다. 다른 미배포 마이그레이션이 있는지 먼저 확인한다.
   - [무료 슬롯 추가 차단](../../supabase/migrations/20261214000000_disable_free_recording_slot_opening.sql)
   - [누적 기록일 집계](../../supabase/migrations/20261214000100_track_couple_completed_days.sql)
   - [슬롯 보상 지급](../../supabase/migrations/20261214000200_award_recording_slots.sql)
   - [홈 편지와 공지 발행](../../supabase/migrations/20261214000300_add_home_letters.sql)
3. `supabase_realtime` 발행 대상에 `public.home_letters`가 포함됐는지 확인한다.
   기존 `app_notification_events` INSERT 웹훅이 `send-app-notification`으로 연결돼 있어야 한다.
   웹훅을 중복 등록하지 않는다. 소급 지급한 슬롯은 홈 편지만 생성한다.
4. 지원 앱으로 테스트 커플 두 기기에서 아래 절차를 검증한 후 일반 사용자에게 배포한다.

## 공지 발행

운영자 SQL 콘솔 또는 신뢰할 수 있는 서버의 서비스 역할에서만 실행한다.
테스트 예시는 실제 테스트 커플 UUID로 바꿔 사용한다. 실행 즉시 편지와 푸시 이벤트가 생성된다.

```sql
select public.publish_service_notice(
  requested_key => 'maintenance-preview-001',
  requested_title => '서비스 점검 안내',
  requested_body => '점검 시간에는 카드 저장이 잠시 지연될 수 있어요.',
  requested_expires_at => now() + interval '1 hour',
  target_couple_id => '<테스트 커플 UUID>'::uuid
);
```

- 전체 발행은 테스트와 **다른 키**를 사용하고 `target_couple_id`를 생략한다. 발행 시점에 활성 상태인 모든 커플에게 전달된다.
- 키는 영문, 숫자, 밑줄, 하이픈으로 1~100자다. 같은 키로 재호출하면 추가 발송 없이 0을 반환한다.
- 제목은 1~80자, 본문은 1~3,000자의 일반 텍스트다. 만료 시각은 미래로 지정한다. 본문에 개인정보나 비밀 값을 넣지 않는다.
- 반환값은 생성된 개인별 편지 수다. 실제 기기 수신 여부는 `push_notification_dispatches`와 `push_notification_deliveries`에서 별도로 확인한다.

## 검증

- 앱을 열어 둔 기기에서는 실시간으로 내 카드 위치에만 편지가 나타난다. 앱을 다시 열거나 연결을 복구하면 미확인 편지를 조회한다.
- ‘둘의 공간과 단짠 소식’ 설정이나 기기 알림을 끈 사용자는 홈에서 편지를 확인할 수 있다. 푸시 본문은 고정 문구이며 공지 원문을 담지 않는다.
- 푸시를 누르면 홈으로 이동한다. 기기 알림 권한, 네트워크, 운영체제에 따라 수신 시점이 달라질 수 있다.
- 여러 편지는 한 봉투에서 선택한다. ‘확인’을 누르면 해당 사용자에게서 선택한 편지만 사라진다. 마지막 편지를 확인하면 내 카드나 작성 버튼이 다시 보인다.
- 만료된 공지는 조회에서 제외한다. 읽음·만료·연결 해제된 편지는 푸시 발송 및 재시도 전에 걸러낸다.
