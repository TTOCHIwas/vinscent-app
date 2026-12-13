# 단짠 iOS 1.0.0 출시 점검표

2026-12-13 KST · main `1155647278a26327ba6333b6572ab8209f3c2e97` · X240 · 후보 빌드 `2026121303`

**판정은 App Store 심사 제출 보류.** 가입 흐름과 개인정보 처리 변경은 로컬 작업본에 반영했다. 아래 기준 빌드에는 포함되지 않았다. Android 정식 출시와 Google Play 소재는 이번 iOS 승인 조건에서 제외한다.

이번 점검은 저장소 코드, 로컬 자동 검사, 이전 검증 기록을 대상으로 했다. 최초 감사 때 운영 서버와 콘솔은 조회하지 않았다. [이번 TestFlight 실행](https://github.com/TTOCHIwas/vinscent-app/actions/runs/49065954599)은 요청 기록만 사용했다. 업로드 성공, Apple 처리 완료와 설치 가능 여부는 각각 별도 확인이 필요하다.

## 후속 작업 · 2026-12-13

아래 1~3절은 수정 전 기준선이다. 라우터가 계정 설정 페이지를 차단하는 기존 규칙은 유지했다. 인증 단계별로 필요한 동작만 [계정 관리 바텀시트](../../apps/mobile/lib/features/account/presentation/setup_account_button.dart)에서 직접 실행한다.

| 항목 | 작업본에서 확인한 사항 | 남은 확인 |
|---|---|---|
| 01·02 계정 접근 | 닉네임·생년월일, 안전 약관, 초대·입력, 초대 대기, 만난 날, 질문 시간, 초기 캐릭터, 상대 설정 대기에 버튼을 적용했다. 취소 시 입력을 유지하고 삭제 시 기존 컨트롤러를 호출한다. 재인증 전후 사용자도 대조한다. | 새 서명본에서 두 로그인 수단별 재로그인과 전용 테스트 계정 삭제, Apple 철회, 서버 정리를 확인한다. |
| 03 위치 | 앱의 [요청 본문](../../apps/mobile/lib/features/ai/data/ai_proactive_suggestion_repository.dart)에서 소수 둘째 자리로 반올림한다. 거부·비정상 좌표는 제외한다. | 실기기 위치 허용·거부, 실제 로그 보관 여부와 App Privacy를 대조한다. |
| 04 운영 저장 위치 | 운영자 설명에 따라 DB와 원본은 X240, 백업은 연결된 외장 하드로 정책 원문을 수정했다. 도쿄 리전 표기는 제거했다. | 비대화형 SSH 인증 실패로 실환경은 미측정이다. 보관 국가·외부 사본 유무·백업 만료 및 복원·공개 웹 배포 상태는 추가 확인한다. |
| 05 로그아웃 푸시 정리 | 토큰 조회·해제 실패 시 FCM 토큰 삭제를 시도한다. 이전 세션의 지연된 등록 및 구독을 차단한다. | 서버 해제와 FCM 삭제가 모두 실패해도 로그아웃을 허용한다. 오프라인 후 실제 이전 계정 알림 수신 여부를 두 기기에서 확인한다. |

**수정 후 검사** — 앱 라우팅, 출시 설정, 가입, 인증, 커플, 계정, 안전, 설정, 알림, 캐릭터, AI 위치 관련 Flutter 테스트 402개와 정책 웹 테스트 16개, Node 출시 테스트 77개가 통과했다. 정적 분석, 정책 웹 사전 검사 및 정적 빌드도 통과했다. 테스트용 로그인 표기와 가짜 삭제 실행기를 사용했으며 실제 사용자 계정·토큰을 조작하지 않았다. iOS 27의 별도 iPhone 18 Pro 시뮬레이터에서 연결 화면, 계정 관리, 삭제 확인창까지 표시를 확인했다. 미리보기는 ML Kit를 제외하고 테스트용 Apple 표시를 사용했다.

커플 없는 계정은 [DB 삭제 함수](../../supabase/migrations/20260729002000_add_account_shared_data_deletion.sql)에서 연결 수 0을 반환할 수 있다. [서버 삭제 절차](../../supabase/functions/delete-account/account_deletion_service.ts)는 공유 데이터 정리 뒤 인증 계정을 삭제한다. 이 내용은 저장소 구현을 검토한 결과이며 운영 사용자 삭제는 수행하지 않았다.

### Apple 심사용 계정

- [x] 운영자가 기존 카카오 계정을 Apple 심사용으로 준비했다고 확인했다.
- [ ] 새 기기에서 심사자가 별도 도움 없이 카카오로 로그인할 수 있는지 확인한다.
- [ ] 로그인 후 커플 연결 상태와 검토용 데이터를 확인하고, 실제 경로에 맞춰 심사 메모를 확정한다.

## 1. 제출 전 조치

P0는 실제 데이터 노출·유실이나 실행 불가 등 출시 중단 사유다. 이번 범위에서 재현한 P0는 없다. P1은 제출 전 수정 또는 확인을 마쳐야 하는 항목이다. 체크할 때는 아래 기록표에 근거를 남긴다.

| 완료 | 우선순위 · 담당 | 관찰과 영향 | 완료 기준 |
|---|---|---|---|
| [ ] | P1 · 앱 · 01 | 닉네임 입력 단계에서 다른 계정으로 돌아갈 수 없다. 생년월일 단계의 이전 버튼은 닉네임으로만 돌아간다. | 두 단계에서 로그아웃을 취소하면 입력이 유지된다. 확인하면 로그인으로 돌아가며 새 계정에 이전 입력이 남지 않는다. |
| [ ] | P1 · 앱 · 02 | 안전 약관에 동의하면 커플을 연결하기 전까지 계정 관리 접근이 막힌다. 상대방이 Android라면 연결을 완료할 수 없다. | 아래 여섯 상태에서 상대방 도움 없이 본인 계정 삭제를 시작하고 취소할 수 있다. 기존 안전 약관 및 공유 콘텐츠 접근 제한은 유지한다. |
| [ ] | P1 · 앱·개인정보 · 03 | iOS 개인정보 문서는 서버 전송 전에 좌표를 줄인다고 설명한다. 실제로는 기기가 반환한 좌표를 보내고 서버가 날씨 제공자 호출 직전에 반올림한다. | 기기에서 첫 전송 전 소수 둘째 자리로 줄이고 요청 본문 테스트를 추가하는 방식을 권장한다. 거부 시 좌표 미전송, 서버 측 재처리, 로그 보관 및 Apple 신고 범위도 확인한다. |
| [ ] | P1 · 운영 · 04 | 정책 웹은 주 DB와 Storage를 일본 도쿄로 표기한다. X240 대상의 실제 저장·백업 위치를 그 문구로 입증할 수 없다. | 운영 주체가 실환경의 DB, 원본 파일, 백업, 외부 처리 경로를 확인한다. 실제 구성과 공개 정책, 스토어 답변을 맞추고 공개 URL에서 재검사한다. |
| [ ] | P1 · 심사 · 05 | 로그인 UI는 카카오·Apple이다. 심사 메모는 이미 연결된 두 계정을 전제로 한다. 실제 심사용 접근 증빙은 미확인이다. | 새 기기에서 팀원의 일회성 인증 도움 없이 로그인하고 준비된 커플의 카드·질문·녹음·AI·신고를 열어 본다. 실제 접근 수단은 콘솔 전용 필드에서 관리한다. |
| [ ] | P1 · 디자인 · 06 | 저장소 검사에서 iPhone, iPad 제출 이미지가 모두 0장이다. 저장소 밖의 자산 유무는 확인하지 않았다. | 심사용 가상 데이터로 양쪽 기기에서 촬영하고 제품 페이지에 등록한다. 실제 사용자 사진·목소리·초대 코드·개인정보를 제외한다. |
| [ ] | P1 · QA·운영 · 07 | 최신 서명본의 실기기 인증·알림·위젯·삭제 및 복원 증빙이 부족하다. | 4절의 필수 시나리오를 같은 후보 빌드로 검증하고 결함 수정 후 영향 범위를 재실행한다. |

### 수정 전 계정 경로 재현

실제 [라우터](../../apps/mobile/lib/app/application/app_route_redirect_policy.dart)에서 인증 상태를 로그인으로 고정하고 프로필·약관·커플 상태를 바꿔 `/settings/account` 요청을 여섯 번 평가했다. 임시 Flutter 테스트에서 반환 경로를 관찰했다. 이 검사는 삭제 API를 호출하지 않는다.

| 상태 | 계정 관리 요청 결과 |
|---|---|
| 프로필 생성 전 | `/onboarding`으로 이동 |
| 프로필 생성 후 안전 약관 미동의 | 계정 관리 허용 |
| 동의 후 커플 없음 | `/couple`로 이동 |
| 초대 코드 발급 후 대기 | `/couple/waiting`으로 이동 |
| 상대방이 초기 설정 중 | `/couple/setup/waiting`으로 이동 |
| 커플 설정 완료 | 계정 관리 허용 |

- [온보딩](../../apps/mobile/lib/features/onboarding/presentation/onboarding_screen.dart)과 [상태](../../apps/mobile/lib/features/onboarding/application/onboarding_state.dart)의 첫 단계에는 이전 동작이 없다. [안전 약관](../../apps/mobile/lib/features/safety/presentation/ugc_safety_policy_screen.dart)에는 로그아웃과 계정 관리가 모두 있다.
- [커플 연결](../../apps/mobile/lib/features/couple/presentation/couple_entry_screen.dart)의 계정 변경은 구현돼 있다. [초대 대기](../../apps/mobile/lib/features/couple/presentation/couple_waiting_screen.dart)에서는 초대를 취소해야 돌아간다. 계정 전환을 위해 초대 코드를 무효화할 필요가 없도록 개선한다.
- 라우터 45–74행과 124–142행에서 초기 설정 담당자와 대기자 모두 확인한다. 일반 설정 전체를 열지 않고 본인 계정 관리만 허용한다. 프로필이 없을 때 [계정 화면](../../apps/mobile/lib/features/settings/presentation/account_settings_screen.dart)의 닉네임 편집, 뒤로 가기, 삭제, 재인증 취소를 별도 검증한다.
- [웹 삭제 안내](../../apps/policy-web/app/account-deletion/page.tsx)는 닉네임과 등록 이메일을 요구한다. 프로필 생성 전 또는 Apple 이메일 가리기 사용자가 요청할 수 있는지도 확인한다. [Apple 계정 삭제 지침](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion)은 앱에서 삭제를 쉽게 찾을 수 있어야 한다고 안내한다.

### 수정 전 개인정보와 코드 대조

- [위치 조회](../../apps/mobile/lib/features/ai/application/ai_current_location_service.dart) 45–54행 → [추천 요청](../../apps/mobile/lib/features/ai/data/ai_proactive_suggestion_repository.dart) 43–51행 → [날씨 클라이언트](../../services/ai-api/src/infrastructure/met-norway-forecast-client.ts) 62–63행, 234행 순서다. 낮은 정확도 요청만으로 전송 자릿수가 보장되지는 않는다. [iOS 선언](ios-privacy-declaration.md) 69행과 [데이터 지도](privacy-data-map.md) 44–52행의 처리 시점이 다르다. 실제 정밀 위치 저장이나 유출을 확인한 것은 아니다. [Apple 개인정보 신고 기준](https://developer.apple.com/app-store/app-privacy-details/)
- [정책 웹](../../apps/policy-web/app/privacy/page.tsx) 122–123행, [기존 리전 근거](policy-web-release-gates.md) 86–93행과 [iOS 빌드 대상](../../.github/workflows/ios-release.yml) 90·161행을 대조한다. 정책 사전 검사는 운영 위치나 공개 배포 상태를 검증하지 않는다.
- [AI 동의 화면](../../apps/mobile/lib/features/ai/presentation/widgets/ai_learning_dashboard_view.dart)과 [생성 결과 신고](../../apps/mobile/lib/features/ai/presentation/widgets/ai_generated_content_info_sheet.dart)가 있다. 실제 전송 범위, 동의 전·철회 후 처리 중단, 신고 접수와 운영자 조치까지 확인한다. [Apple 심사 지침 1.2, 2.1, 5.1.2](https://developer.apple.com/app-store/review/guidelines/)

## 2. 이전 검증에서 승계할 근거

| 근거 | 인정 범위 | 다시 확인할 부분 |
|---|---|---|
| [이전 TestFlight 실행](https://github.com/TTOCHIwas/vinscent-app/actions/runs/34006138419) · 과거 작업 기록 | 서명·업로드 경로의 성공 이력. 오류 근거 없이 키나 인증서를 재발급하지 않는다. | 당시와 현재의 Podfile, 잠금 파일, Xcode 프로젝트, Info.plist가 달라졌다. 최종 서명본의 앱·위젯 권한과 개인정보 보고서를 대조한다. |
| 11월 12일 X240 검증 보고서 · 격리 환경 | 두 계정의 이미지·음성 원본 일치, 제3자 접근 차단, Realtime, AI 피드백 생성 및 접근 제한, 구성 복원 검사 | 출시 환경의 변경된 데이터 경로와 운영 백업 복원. 기존 실험 결과를 현재 운영 실적으로 합산하지 않는다. |
| 11월 로그인 기록 | 별도 환경에서 Apple과 카카오 로그인 및 재시작 이력 | 이번 X240 서명본에서 두 제공자별 세션 복원 및 계정 전환. 기존 Apple 사용자 이전은 해당 대상이 생기면 재검토한다. |
| 12월 13일 시뮬레이터 | Apple 로그인 사용자 확인, 별도 화면 빌드에서 계정 변경 버튼 배치 확인 | 업데이트 뒤 닉네임 화면에서 로그인 화면으로 바뀐 관찰이 있다. 원인 미확정. ML Kit를 포함한 실기기 업데이트와 재실행으로 구분한다. |
| 직전 커밋 d0dd2d3e 로컬 전체 테스트 | 1,888개 통과, 테스트용 Supabase 설정 필요 2개 건너뜀 | 이후 변경은 커플 연결 화면과 라우팅 테스트 두 파일이다. 아래 최신 선별 결과와 중복 합산하지 않는다. |

## 3. 이번에 직접 수행한 검사

| 검사 | 결과 |
|---|---|
| scripts/check_ios_release_mac.sh + 기준 SHA | 통과. Xcode 27.0, iPhoneOS SDK 27.0, Flutter 3.50.2, CocoaPods 1.17.0 |
| Dart 포맷 및 flutter analyze --no-pub | 896개 파일 변경 없음, 분석 문제 없음 |
| Flutter 출시·커플·인증·가입·안전·계정·홈 위젯 | 297개 통과 |
| Flutter 앱 라우팅·알림·기기 캘린더·위치 및 추천·녹음 로직 | 152개 통과 |
| Node tests/release | 77개 통과 |
| 정책 웹 사전 검사, 한국어 스토어 문구 검사 | 둘 다 통과. 공개 URL 접근·내용의 정확성·심사 승인은 별도 |
| 스토어 자산 검사 1.0.0+2026121303 | 실패. 프로젝트 목표는 iPhone 6.9형 8장, iPad 13형 8장. 현재 양쪽 0장. Android 자료도 누락되어 공용 검사는 iOS만 준비해도 실패할 수 있다. |

[Apple 스크린샷 규격](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)에 맞춰 iPhone과 지원하는 iPad의 필수 사이즈를 준비한다. 8장씩은 [내부 제작 계획](store-creative-assets.md)이다. 공용 검증에서 iOS 결과를 분리해 기록하고 Google Play 정식 출시까지 기다리지 않는다.

## 4. 다음 실행 순서

1. **계정 경로 검증** — 위 여섯 상태에서 계정 관리 바텀시트와 계정 변경을 함께 점검한다. 준비된 카카오 계정의 커플 연결 상태도 확인한다.
2. **개인정보 정합성** — 위치 처리와 보관 위치를 확정한다. 앱에서 개인정보·약관·고객지원 링크를 열고 비로그인 상태에서도 웹 삭제·안전 안내를 확인한다. 최종 archive에서 제3자 SDK까지 포함한 개인정보 보고서를 대조한다.
3. **서명본 검증** — 실제 iPhone 두 대와 iPad에서 아래 항목을 기록한다. 테스터의 기존 계정 대신 전용 테스트 계정을 사용한다.
4. **심사 제출** — [제출 문안](app-store-connect-submission-ko.md)을 최신 빌드에서 재현한다. 스토어 설명 첫 부분과 초대 화면에 상대방도 지원되는 Apple 기기가 필요함을 안내한다. 현재는 코드 복사만 제공한다. Android 요청 수집은 공개 지원 경로부터 시작하고 초대 코드를 전달하지 않는다.
5. **출시 승인** — 국가·가격·연령·연락처·권리·수출 신고·수동 출시 여부를 확인한다. 약관상 만 14세 이상 기준과 [Apple 연령 등급](https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating)을 대조한다. 이전 문서의 Google Play 국가 일치 조건을 자동 적용하지 않는다.

### 실기기와 운영 검증 기록표

[전체 QA](mobile-release-qa.md)와 [성능 기준](mobile-performance-baseline.md)을 함께 사용한다. 각 행에 날짜, 빌드, OS, 결과 및 증빙 위치를 기록한다. 계정 식별자·인증값·실사용자의 사진은 기록하지 않는다.

| 확인 | 통과 기준 | 기록 |
|---|---|---|
| [ ] 로그인 | 신규 설치, 이전 버전 업데이트, 강제 종료 후 재시작, 카카오↔Apple 전환. 데이터와 알림 대상이 현재 사용자와 일치한다. | 미확인 |
| [ ] 오프라인 로그아웃 | 토큰 해제 실패 뒤 다른 계정으로 전환하고 이전 계정 알림·이미지·위젯이 보이지 않는지 확인한다. | 미확인 |
| [ ] 커플 및 접근 범위 | 두 기기의 카드·질문·녹음·일정 동기화, 연결 해제·재연결·차단 후 접근 범위가 정책과 일치한다. | 미확인 |
| [ ] 권한 및 성능 | 카메라 첫 허용·거부·재허용, 얼굴 인식, 사진 저장, 마이크, EventKit 동기화·해제, 캘린더 지연 및 iPad 회전·큰 글씨를 확인한다. | 미확인 |
| [ ] APNs 및 WidgetKit | 전경·배경·종료 수신과 탭 이동, iOS 18 이상 위젯 녹음·재생·반복 삭제. iOS 27에서 재실행 시 충돌이 없다. | 미확인 |
| [ ] 계정 삭제 | 삭제 취소, Apple 재인증·권한 철회, 삭제 후 세션·위젯·서버 파일 정리, 상대방 개인 계정 존속을 확인한다. | 미확인 |
| [ ] 운영 | X240의 최신 백업을 분리된 환경에서 복원한다. 푸시·신고·삭제 작업의 실행 및 재시도, 관리자 경보, 이전 버전 복귀 절차를 확인한다. | 미확인 |

푸시 해제는 [인증 정리](../../apps/mobile/lib/features/auth/application/auth_sign_out_service.dart)에서 실패해도 로그아웃을 계속한다. [푸시 저장소](../../apps/mobile/lib/features/notifications/data/push_token_repository.dart) 186–202행과 291–305행의 토큰 없음·시간 초과가 검증 대상이다. 실제 오발송이 확인되면 P0로 전환한다.
