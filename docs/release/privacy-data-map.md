# 단짠 개인정보 데이터 맵

이 문서는 앱 코드, Supabase migration, Edge Function을 기준으로 확인한
개인정보 처리 흐름의 내부 기준 문서다. 공개 개인정보처리방침과 스토어
데이터 공개 항목은 이 문서와 일치해야 한다.

## 1. 수집 및 생성 데이터

| 분류 | 실제 데이터 | 처리 목적 | 저장 위치 |
|---|---|---|---|
| 계정 및 인증 | Supabase 사용자 ID, 소셜 로그인 제공자와 제공자 식별자, Apple이 최초 제공하는 이메일·이름 | 로그인, 계정 식별, Apple 계정 삭제 시 토큰 철회 | Supabase Auth |
| 프로필 | 닉네임, 생일 | 만 14세 이상 이용 확인, 앱 표시, 온보딩, 커플 캘린더의 기본 생일 일정 | Supabase Database |
| Android 출시 알림 (선택, 웹) | 이메일, 신청 시각, 동의 문구 버전 | 출시 1회 안내 후 삭제, 철회 시 삭제, 최대 180일 | 직접 신청은 X240의 별도 비공개 테이블, 메일 신청은 운영자 문의함. 계정·초대 코드와 연결하지 않음 |
| 커플 관계 | 초대 코드, 두 사용자 ID, 만난 날, 시간대, 연결·해제·차단 상태 | 커플 연결, 공유 날짜 계산, 접근 제어, 보관 및 재연결 | Supabase Database |
| 카드 | 카드 이미지, 사진, 그림, 텍스트, 편집 장면 데이터, 작성자와 작성일 | 커플 카드 작성·공유·다운로드 | Supabase Database·Storage |
| 질문과 답변 | 고정·AI 질문, 두 사용자의 답변, 답변 시각 | 커플 질문 기능, 기록 조회, 기억 추출과 질문 추천 | Supabase Database |
| 녹음 | 음성 파일, 길이, 작성자, 슬롯 제목, 슬롯 그림과 홈 배치 | 음성 녹음·재생·보관·홈 배치·위젯 | Supabase Database·Storage, 기기 임시 저장소 |
| 커플 캐릭터 | 그림 미리보기와 편집 데이터, 마지막 수정자 | 커플 캐릭터 표시·수정·위젯 | Supabase Database·Storage |
| 공유 일정 | 제목, 날짜, 반복 여부, 메모, 그림, 개인별 알림 여부·시점 | 공유 일정 관리, 캘린더 표시, 일정 알림 | Supabase Database·Storage |
| AI 동의 및 학습 | AI 동의 상태, 기억 후보, 근거 답변 ID, 신뢰도, 확인·거절 결정, 개인화 상태 | 단계별 개인화와 사용자 검토 | Supabase Database |
| AI 질문과 결과 | 직접 질문, AI 답변, 기존 한마디 기록, 추천 질문, 선제 추천 노출 횟수 | AI 질문·추천 제공과 중복·쿼터 제어 | Supabase Database, 일부 기기 캐시 |
| AI 실행 진단 | 작업 종류, 모델, 프롬프트 버전, 입력 답변 ID, 토큰 수, 지연 시간, 상태와 오류 코드 | 작업 재시도, 장애 분석, 비용·품질 관찰 | Supabase Database |
| 위치 및 날씨 | 사용 시점의 저정밀 현재 위도·경도, 날씨 결과 | 개인화 완료 사용자의 일회성 선제 추천 | 요청 중 메모리, MET Norway 요청 |
| 알림과 설치 식별자 | Firebase 설치 식별자, FCM·APNs 토큰, 플랫폼, 앱·OS·기기 환경 정보, 활성 상태, 알림 선호, 발송·성공·실패 기록 | 푸시 알림 등록·발송, 사용자 설정 적용, 재시도와 장애 분석 | Firebase Installations·Cloud Messaging, Supabase Database |
| 안전 이용 동의 | 정책 종류, 정책 버전, 동의 시각 | 공유 콘텐츠 작성 전 현재 안전 이용 약속 동의 확인, 정책 변경 시 재동의 | Supabase Database |
| 신고·차단·검토 | 신고자·대상 사용자, 신고 대상, 사유, 선택적 상세 설명, 처리 상태, 검토자·검토 시각·결정 이력, 제한된 콘텐츠 스냅샷, 차단 관계, 모더레이션 알림 시도·상태·오류 | UGC·AI 안전 신고 검토와 감사, 운영 알림 재시도, 동일 사용자 재연결 제한 | Supabase Database |
| 신고 운영 알림 | 신고 ID, 대상 종류, 사유 분류, 신고 시각, 상세 설명·스냅샷 존재 여부 | 새 신고의 운영 검토 요청과 중복 방지 | 비공개 Discord 안전 신고 채널 |
| 기기 로컬 데이터 | 인증 세션, 선제 추천 캐시, 캘린더 표시 설정, 이전 버전의 한마디 노출 상태, 미완료 녹음, 위젯 표시 데이터 | 로그인 유지, 성능, 복구, 개인 설정, 위젯 | 보안 저장소, SharedPreferences, 앱 전용 파일, OS 위젯 저장소 |

## 2. 외부 처리자와 전송 범위

| 처리자 | 전송 데이터 | 목적 | 코드상 보호 조치 |
|---|---|---|---|
| Supabase | 위 표의 서버 저장 데이터와 인증 토큰 | 인증, Database, Storage, Realtime, Edge Functions | RLS, 서버 전용 RPC, 비공개 Storage bucket |
| Kakao | 카카오 로그인 요청과 OAuth/OIDC 토큰 | 카카오 계정 로그인 | 앱은 사용자 프로필 API를 별도로 조회하지 않고 토큰을 Supabase 세션 교환에 사용 |
| Apple | Apple 로그인 요청, 인증 코드, ID 토큰 | Apple 계정 로그인과 계정 삭제 시 권한 철회 | nonce 검증 흐름, 삭제 시 재인증 및 Apple 토큰 철회 |
| Cloudflare Workers AI | 질문, 답변, 확인된 기억, 최근 질문 문맥 | Mistral Small 3.1 24B 기반 기억 후보·질문·직접 답변·선제 추천 생성 | 이름과 실제 사용자 ID를 `partner_a`, `partner_b`로 치환, 구조화 출력 검증, 민감 주제 차단 |
| Firebase Installations·Cloud Messaging | 앱 시작 시 생성되는 Firebase 설치 식별자와 SDK가 처리하는 앱·OS·기기 환경 정보, 알림 허용 후 등록하는 FCM·APNs 토큰, 알림 제목·본문·라우팅 데이터 | Android·iOS 앱 설치 식별과 푸시 전달 | 앱 서버의 알림 토큰 등록은 알림 권한 상태를 확인하고, 권한 철회 또는 토큰 무효화 시 해당 기기 토큰을 비활성화하며 전송 결과를 기록 |
| MET Norway | 소수 둘째 자리로 반올림한 위도·경도 | 현재 날씨와 일몰 맥락 조회 | 서버 프록시, 저정밀 위치, 짧은 타임아웃, 제공자 캐시 지침 준수, 실패 시 위치 없는 추천으로 전환 |

현재 의존성에는 광고 SDK와 사용자 행동 분석 SDK가 없다.
`profiles.avatar_url` 필드는 스키마와 읽기 모델에만 존재하며 현재 앱에는
이를 입력하거나 업로드하는 흐름이 없다.

## 3. 위치 처리 경계

- Android는 `ACCESS_COARSE_LOCATION`만 요청한다.
- 앱은 `LocationAccuracy.low`로 현재 위치를 한 번 조회한다.
- 앱에서 위도·경도를 소수 둘째 자리로 반올림한 뒤 선제 추천 Edge Function 요청 본문으로 전달한다. 위치가 없거나 유효 범위를 벗어나면 좌표를 제외한다.
- 서버도 MET Norway 전송 전 소수 둘째 자리로 반올림한다.
- Locationforecast와 Sunrise 응답은 제공자의 만료·재검증 헤더에 따라
  실행 중인 Edge Function 인스턴스의 메모리에만 캐시한다.
- 좌표는 Supabase 테이블에 저장하지 않는다.
- 선제 추천 결과와 일일 생성·노출 횟수만 기기 및 서버에 제한적으로 남는다.

## 4. AI 처리 경계

- Workers AI에는 실제 사용자 ID와 닉네임 대신 `partner_a`, `partner_b`를 전달한다.
- Cloudflare는 명시적인 동의 없이 고객 입력과 생성 결과를 모델 학습이나 서비스 개선에 사용하지 않는다고 밝히고 있다.
- 질문·답변 본문과 사용자가 확인한 기억은 기능 제공에 필요한 범위에서 전달한다.
- 24개 기초 질문 완료 전에는 개인화 질문을 활성화하지 않는다.
- AI 실행 로그에는 프롬프트 원문을 저장하지 않는다.
- 생성 결과는 기능별 테이블에 저장하며, 실행 로그에는 모델·버전·토큰·지연·오류 상태를 저장한다.
- 민감 카테고리는 별도 동의 전 기억으로 활성화하지 않는다.
- AI 생성 콘텐츠는 앱에서 작은 AI 표시와 신고 진입점을 제공한다.

## 5. 보관과 삭제

| 상황 | Database | Storage | 기기 |
|---|---|---|---|
| 정상 이용 | 계정과 커플 기능 제공 기간 동안 유지 | 비공개 bucket에 유지 | 기능별 캐시·임시 파일 유지 |
| 일반 커플 연결 해제 | 공유 데이터 30일 보관, 읽기 전용 접근과 명시적 재연결 허용 | 30일 보관 | 현재 세션 상태 갱신 |
| 상대방 차단 | 연결 즉시 해제, 공유 데이터 30일 보관하되 양쪽에서 숨김 | 30일 보관 | 차단·연결 상태 갱신 |
| 30일 안에 같은 커플 재연결 | 기존 공유 데이터 복원 | 기존 파일 재사용 | 서버 상태 재동기화 |
| 보관 만료 | 커플 행과 연쇄 참조 데이터 삭제 | 정리 큐를 통해 비동기 삭제 | 다음 동기화 시 제거 |
| 일반 해제 후 즉시 삭제 | 커플 공유 데이터 즉시 삭제 요청 | 정리 큐를 통해 비동기 삭제 | 다음 동기화 시 제거 |
| 계정 삭제 | 사용자가 속한 모든 커플 공유 데이터 삭제 후 Auth 사용자 삭제 | 모든 커플 Storage 객체를 정리 큐로 전달 | AI 캐시, 캘린더 설정, 이전 버전의 한마디 상태, 녹음 임시 파일, 위젯 데이터 삭제 |

계정 삭제는 Apple 계정이면 재인증 후 Apple 권한을 먼저 철회한다. 서버의
관계형 데이터 삭제가 성공한 뒤 Storage 파일 삭제가 비동기 정리 큐에서
완료된다.

### 진단·안전 기록의 현재 수명

`20260803000000_enforce_operational_data_retention.sql`은 매일 03:17 KST에
서버 내부 정리 함수를 실행한다. 처리 중이거나 재시도 가능한 작업과 미처리
신고는 기간 정리 대상에서 제외한다.

| 기록 | 자동 파기 | 계정·커플 삭제 시 동작 | 보존 경계 |
|---|---|---|---|
| `ai_processing_jobs` | 완료·실패·취소 후 90일이 지난 작업 삭제 | 커플 삭제 시 연쇄 삭제 | 대기·처리 중 작업 유지 |
| `ai_runs` | 90일 후 참조 없는 실행 삭제, 기능 결과가 참조하는 실행은 상세 진단만 제거 | 커플 삭제 시 연쇄 삭제 | 참조 실행은 작업 종류·공급자·모델·프롬프트 버전·처리 및 안전 상태만 유지 |
| `push_notification_dispatches` | 전송 완료 또는 재시도 소진 후 90일이 지난 기록 삭제 | 수신자 계정 삭제 시 연쇄 삭제 | 처리 중·재시도 가능 기록 유지 |
| `push_notification_deliveries` | 90일이 지난 기록 중 처리 중·재시도 가능 dispatch에 필요하지 않은 기록 삭제 | 수신자 ID는 `null`로 바뀔 수 있음 | 활성 재시도 근거 유지 |
| `safety_reports` | 검토 완료일부터 1년 후 삭제 | 신고자 계정 삭제 시 연쇄 삭제 | 미처리 신고는 검토 완료까지 유지 |
| `safety_report_reviews`, `safety_moderation_alerts` | 원본 신고와 함께 삭제 | 원본 신고 삭제 시 연쇄 삭제 | 원본 신고와 동일한 수명 적용 |
| `user_blocks` | 별도 만료 없음 | 차단 해제 또는 어느 한 계정 삭제 시 제거 | 공개 정책에 유지 조건 명시 |

현재 구조는 계정 삭제 뒤에도 신고 기록을 별도로 보관하지 않는다. 신고
기록을 일정 기간 익명 보관하려면 신고자 외래키를 제거하는 것만으로는
충분하지 않으며, 신고자·대상자·커플·콘텐츠 스냅샷에서 재식별 가능성을
제거하는 별도 익명화 경계가 필요하다.

## 6. 운영 결정과 남은 외부 확인

- 대표자 조준희와 공개 문의 이메일을 정책에 표시한다.
- 정책 시행일은 2026년 8월 3일이다.
- AI·알림 상세 진단은 90일, 검토 완료 신고는 검토일부터 1년 보관한다.
- 미처리 신고는 검토 완료까지 보관하며, 신고자가 계정을 삭제하면 현재
  계정 삭제 경계에 따라 함께 제거한다.
- 신고 운영 담당자는 대표자 조준희이고 최초 검토 목표는 접수 후 7일이다.
- 외부 계정 삭제는 등록 이메일 일회용 코드를 확인하고 확인 완료일부터
  10일 이내에 같은 문의 대화로 결과를 알린다.
- 외부 처리자별 계약상 역할, 국외 이전 리전·시점·방법과 처리자 보유기간은
  스토어 설문을 제출하기 전에 계약 문서와 운영 계정에서 별도로 확인한다.

## 7. 출시 전 코드·설정 확인 항목

- iOS Runner와 위젯에 각각 `PrivacyInfo.xcprivacy`가 있으며 target
  Resources 포함 여부를 자동 테스트한다. 실제 배포 archive의 통합
  Privacy Report 검증은 Mac에서 남아 있다.
- Android와 iOS 권한 설명은 공개 정책의 실제 이용 목적과 맞춰야 한다.
- 서비스 가입과 이용은 만 14세 이상으로 제한한다. 앱은 생일 선택 단계에서
  `app_age_policy.dart`로 안내와 진행 가능 여부를 계산하고, Database는
  `20260730000000_enforce_profile_minimum_age.sql`의 프로필 쓰기 트리거로
  우회 저장을 차단한다.
- AI 실행, 푸시 발송과 신고 기록의 기간 기반 자동 정리 migration이
  구현돼 있으며 운영 Database 적용과 첫 실행 결과 확인이 남아 있다.
- 공개 개인정보처리방침 URL과 외부 계정 삭제 요청 URL이 아직 없다.
- 앱 설정에 개인정보처리방침·이용약관 링크가 구현됐으며, 릴리스 빌드에
  `POLICY_BASE_URL`을 주입해야 한다.
- `ugc-safety-v1` 안전 이용 약속 페이지는 구현됐지만 공개 배포 URL은 아직 없다.
- Google Play의 1:1 UGC 요구에 필요한 안전 약속 동의, 신고와 사용자
  차단 경계는 구현돼 있다. Apple Guideline 1.2의 게시 전 필터링 방법은
  iOS 제출 전에 별도로 확정해야 한다.
- 신고 모더레이션 알림 큐와 최소 메타데이터 전송 워커, 비공개 Discord
  채널, 담당자와 최초 검토 목표가 정해졌다. 운영 배포 후 실제 수신과
  재시도 증빙 확인은 남아 있다.

## 8. 주요 근거 파일

- `apps/mobile/lib/features/auth/data/apple_auth_client.dart`
- `apps/mobile/lib/features/auth/data/kakao_auth_client.dart`
- `apps/mobile/lib/features/auth/data/social_session_repository.dart`
- `apps/mobile/lib/features/profile/data/profile_repository.dart`
- `apps/mobile/lib/core/date/app_age_policy.dart`
- `apps/mobile/lib/features/ai/application/ai_current_location_service.dart`
- `apps/mobile/lib/features/ai/data/ai_proactive_suggestion_repository.dart`
- `apps/mobile/lib/features/notifications/data/push_token_repository.dart`
- `apps/mobile/lib/features/safety/presentation/ugc_safety_policy_screen.dart`
- `apps/mobile/lib/features/account/application/account_local_data_cleanup.dart`
- `apps/mobile/ios/Runner/PrivacyInfo.xcprivacy`
- `apps/mobile/ios/VinscentWidgets/PrivacyInfo.xcprivacy`
- `apps/policy-web/app/safety/page.tsx`
- `docs/release/ios-privacy-declaration.md`
- `supabase/functions/delete-account/`
- `supabase/functions/_shared/push.ts`
- `services/ai-api/src/domain/learning-contract.ts`
- `services/ai-api/src/infrastructure/cloudflare-workers-ai-structured-generation-client.ts`
- `services/ai-api/src/infrastructure/met-norway-forecast-client.ts`
- `supabase/migrations/20260720001000_add_ai_consent_memory_and_jobs.sql`
- `supabase/migrations/20260724002000_add_ai_direct_questions.sql`
- `supabase/migrations/20260726000000_add_couple_calendar_events.sql`
- `supabase/migrations/20260729000000_centralize_couple_storage_cleanup.sql`
- `supabase/migrations/20260729002000_add_account_shared_data_deletion.sql`
- `supabase/migrations/20260729004000_add_private_safety_reports.sql`
- `supabase/migrations/20260729005000_add_ugc_safety_report_targets.sql`
- `supabase/migrations/20260729006000_add_user_blocking.sql`
- `supabase/migrations/20260729008000_add_ugc_safety_policy_acceptance.sql`
- `supabase/migrations/20260729009000_enforce_ugc_safety_policy_write_boundary.sql`
- `supabase/migrations/20260729010000_add_safety_moderation_alert_outbox.sql`
- `supabase/migrations/20260729011000_add_safety_report_review_boundary.sql`
- `supabase/migrations/20260730000000_enforce_profile_minimum_age.sql`
- `supabase/migrations/20260803000000_enforce_operational_data_retention.sql`
