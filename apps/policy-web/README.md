# 단짠 정책 웹

단짠의 개인정보처리방침, 서비스 이용약관, 안전 이용 약속, 계정 삭제와
고객지원 안내를 제공하는 정적 웹사이트다.

## 요구 환경

- Node.js `>=22.13.0`

## 명령어

```bash
npm ci
npm run dev
npm run build
npm run build:release
npm test
npm run lint
```

`npm run build`는 개발 및 검증용 정적 파일을 `out`에 생성한다.
`npm run build:release`는 `policy-release-state.json`의 운영 결정과 공개 문서
상태를 먼저 검사하며, 출시 준비가 끝난 경우에만 같은 정적 산출물을 만든다.

## 공개 경로

- `/`: 정책 및 지원 문서 진입점
- `/privacy`: 개인정보처리방침
- `/terms`: 서비스 이용약관
- `/safety`: 안전 이용 약속
- `/account-deletion`: 계정 삭제 안내
- `/support`: 고객지원 안내

## Cloudflare Pages 배포

이 사이트는 서버 함수 없이 `out` 디렉터리만 배포한다. Cloudflare Pages의
Git 연동 프로젝트에는 다음 값을 사용한다.

| 항목 | 현재 모노레포 | 별도 저장소로 분리한 경우 |
| --- | --- | --- |
| Production branch | `main` | `main` |
| Root directory | `apps/policy-web` | 비워 둠 |
| Build command | `npm run build:release` | `npm run build:release` |
| Build output directory | `out` | `out` |
| `NODE_VERSION` | `22.19.0` | `22.19.0` |

첫 배포 후 `<project-name>.pages.dev` 주소가 생성된다. 커스텀 도메인은 이후
Cloudflare Pages의 Custom domains에서 연결할 수 있다. 앱과 스토어에 등록한
기존 주소를 교체할 때는 이미 배포된 앱을 위해 이전 주소도 계속 접근 가능하게
유지하거나 새 주소로 리다이렉트한다.

정적 정책 사이트에는 런타임 비밀값이 필요하지 않다. API 키나 Supabase
서비스 역할 키를 Pages 환경 변수 또는 클라이언트 산출물에 추가하지 않는다.

공개 문서는 `docs/release/privacy-data-map.md`와 실제 서비스 동작을 기준으로
작성한다. 현재 정책 문서는 운영 결정을 반영한 `ready` 상태이며,
`build:release` 검증을 통과한 정적 산출물만 공개한다. 실제 공개 URL 배포와
스토어 등록 완료 여부는 `docs/release/store-submission-checklist.md`에서 별도로
관리한다.

## 커플 초대

`/invite#ABC234`는 테스트용 예시다. 앱은 초대 대기 상태에서만 시스템 공유창에
문구와 링크를 함께 전달한다. URL의 `#` 뒤 여섯 글자는 페이지가 기기에서
읽는다. 정적 HTML과 공용 미리보기에는 코드와 사용자 이름을 넣지 않는다.
초대 링크를 받은 사람은 코드를 알 수 있으므로 실제 링크를 로그나 검토 자료에
붙이지 않는다. 웹은 형식만 검사하며 초대 취소와 사용 여부는 기존 앱의 커플
연결 요청에서 검사한다.

- 카카오톡 미리보기 제목과 설명은 `app/invite/page.tsx`에 있다. 흰 배경의
  `public/invite-preview.png`(1200×630)는 웹 화면 상단에도 사용한다.
  교체 후 웹을 다시 배포한다. 캐시가 남을 때는 새 파일명으로 두 참조를 바꾼다.
- iPhone은 코드 복사 후 설치하거나 기존 앱을 연다. 앱에서 ‘코드 입력’을
  선택하고 붙여넣은 뒤 ‘연결하기’를 눌러야 한다. 설치 전후 자동 연결은 없다.
- Android 출시 알림은 정적 배포 빌드에서 X240의
  `https://danjjan-api.vinscentlab.com/functions/v1/android-waitlist`로 신청한다.
  빌드 시 공개 변수 `NEXT_PUBLIC_ANDROID_WAITLIST_URL`로 주소를 교체할 수 있다.
  빈 문자열로 명시하거나 개발 서버에서 주소를 생략하면 사용자가 고객지원 주소로
  신청 메일을 작성해 보내는 흐름을 제공한다. 메일 앱을 열어도 신청 성공으로
  표시하지 않는다. 이 경로에는 DB 자동 등록 및 정기 삭제가 없으므로 담당자가
  메일함의 신청과 철회를 관리한다. 웹에 서비스 키를 설정하지 않는다.

### 운영 반영 순서

1. 출시 안내 1회, 최대 180일 보관, 발송·철회 시 삭제 조건과 메일 접수 여부를
   운영자가 확인한다. 발송 및 철회 처리는 수동이다. 수신자 목록을 발송 전에
   다시 확인하고 발송 직후 대상 레코드와 임시 사본을 삭제한다.
2. 직접 신청을 사용한다면 인프라 변경 승인 후 X240에
   `20261213000000_android_waitlist.sql` 및 `android-waitlist` 함수를 적용한다.
   회원가입 전 호출 가능한 경로이므로 게이트웨이의 경로별 요청 제한, 본문 비기록,
   허용 출처, 신규 주소 분당 60건 상한과 시간별 삭제 작업을 확인한다.
   출처 제한만으로 요청자나 이메일 소유권을 인증할 수 없다.
3. 웹을 먼저 배포하고 `/invite`, 미리보기 PNG, 소셜 메타데이터, 신청·철회,
   만료 정리를 테스트 데이터로 확인한다. 앱 출시 전 App Store 공개 URL의
   접근 가능 시점도 확인한다.
4. 실기기 카카오톡에서 받은 URL의 `#` 뒤 코드 유지와 카드 노출, 설치 유무별
   동작, 취소한 초대의 연결 거부를 확인한다. 이전 버전의 수신자는 코드 복사로
   연결할 수 있다. 링크가 유효해진 뒤 공유 버튼이 있는 앱을 배포한다.
