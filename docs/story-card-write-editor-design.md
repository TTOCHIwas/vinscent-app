# 스토리 카드 Write 및 편집기 설계

작성일: 2026-07-10

최종 보완: 2026-12-01

## 1. 목적

하루 커플 공용 루프에서 각 사용자가 스토리 카드 한 장을 확정하고, 두 카드가 모두 남아 있을 때만 질문을 생성한다. 기존 질문 답변 구조와 읽기 RPC는 유지하고, 카드 저장·수정·삭제와 질문 생성의 서버 write 경계를 추가한다.

## 2. 확정 요구사항

- 카드 확정은 편집 화면의 `올리기`만으로 수행한다. 서버에는 임시 초안을 저장하지 않는다.
- 하루·커플·사용자 조합당 카드 한 장만 존재한다.
- 두 카드가 모두 존재할 때만 기존 curated 질문 순환 방식으로 질문을 생성한다.
- 질문 생성 전에는 본인 카드만 수정·삭제·재등록할 수 있다. 삭제가 먼저 확정되어 카드가 한 장 이하가 되면 질문은 생성하지 않는다.
- 질문 생성과 동시에 두 카드는 잠기며, 이후 수정·삭제할 수 없다.
- 사진은 카드당 배경 한 장이며, 세로형 4:5 폴라로이드 프레임 내부의 1:1 사진 영역에서 중앙 채우기를 시작점으로 두 손가락 확대·축소·이동을 지원한다. 이동 결과로 사진 영역 일부가 비어도 된다.
- 텍스트는 최대 10개 레이어, 레이어당 500자, 전체 5,000자이며 한 손가락 이동과 두 손가락 확대·축소·자유 회전을 지원한다. 최대 배율은 8배다.
- 드로잉은 고정 색상 팔레트, 캔버스 짧은 변의 8%까지인 굵기 선택, 드로잉 레이어 전용 부분 지우개, 마지막 스트로크 되돌리기를 제공한다. 다시 실행은 이번 범위에서 제외한다.
- 드로잉 도구는 명시적인 `완료` 동작을 제공한다. 사진 카드에서는 배경 조정 상태로, 사진 없는 카드에서는 중립 상태로 전환한다.
- 별도 자르기 버튼은 제거한다. 사진이 있고 드로잉 중이 아니라면 텍스트 제스처가 우선되지 않은 두 손가락 입력으로 배경을 조정한다.
- 카드가 보관 읽기 전용 상태이면 preview만 표시한다. scene JSON과 배경 원본은 앱과 Storage 정책 모두에서 접근시키지 않는다.
- 상대 카드의 최초 업로드·삭제 후 재등록은 새 알림 대상이다. 같은 카드를 수정 저장하는 경우에는 알림을 반복 발송하지 않는다.
- 질문 생성 알림은 기존 `daily_question_enabled`, 상대 카드 업로드 알림은 새 `partner_story_card_enabled`, 상대 답변 완료 알림은 기존 `partner_answer_enabled`를 사용한다.
- `오늘 질문 도착 시각` 설정과 시각 기반 질문 선생성은 제거한다.
- 미답변 리마인드는 질문 생성 시각의 1시간 후에만 발송한다.
- 질문 생성 완료 알림은 두 사용자 모두에게 발송한다.

## 3. 파일 및 데이터 구조

### 3.1 카드 데이터

`public.story_loop_cards`는 기존 preview와 scene 경로에 더해 nullable `background_image_path`, `text_layer_count`, `text_character_count`를 가진다.

- preview: 홈·캘린더·위젯에서 사용하는 완성 PNG
- scene: 편집 재개를 위한 JSON. 배경 변환, 드로잉 stroke, 텍스트 레이어를 저장한다.
- background: 사진 카드만 사용하는 원본 배경 이미지

카드의 `revision`은 DB의 낙관적 동시성 제어값이다. 이미 저장된 카드를 수정할 때 앱은 읽은 revision을 함께 전송한다.

### 3.2 불변 Storage 경로

고정 파일을 먼저 덮어쓰지 않는다. 저장 시 UUID upload revision을 새로 만든다.

```
{coupleId}/loops/{coupleDate}/{authorUserId}/{uploadId}/preview.png
{coupleId}/loops/{coupleDate}/{authorUserId}/{uploadId}/scene.json
{coupleId}/loops/{coupleDate}/{authorUserId}/{uploadId}/background.jpg
```

RPC가 성공해야만 DB가 새 경로를 가리킨다. RPC가 실패하면 앱이 새 upload revision 파일을 정리 요청한다. 성공 뒤 이전 revision 파일은 기존 Storage cleanup 흐름으로 삭제한다. 이 방식은 상대가 두 번째 카드를 저장해 잠그는 순간에도 미확정 편집본이 확정 카드의 preview를 덮어쓰지 않게 한다.

## 4. Write 경계

### 4.1 `upsert_today_story_loop_card`

호출자는 활성 커플의 오늘 날짜에 대해서만 자신의 카드를 저장한다.

1. 앱이 background(선택), preview, scene을 불변 경로에 업로드한다.
2. 앱이 upload revision, 경로, 콘텐츠 flag, 텍스트 계수, 기존 revision을 RPC로 전달한다.
3. RPC는 커플·날짜 advisory lock과 루프 행 lock을 획득한다.
4. 질문이 이미 존재하거나 루프가 잠겼으면 저장을 거절한다.
5. 기존 카드가 있으면 revision 일치를 검증하고 새 경로로 갱신한다. 없으면 새 카드로 삽입한다.
6. 카드 수가 두 장이면 같은 트랜잭션에서 curated 질문을 선택해 `daily_questions.story_loop_id`로 연결하고, 루프 상태를 `question_generated`, `story_edit_locked_at`으로 갱신한다.
7. 질문 생성 전에는 `waiting_partner_card` 상태를 유지한다.
8. 최초 삽입·삭제 후 재등록에는 상대 카드 업로드 이벤트를, 질문 생성에는 두 사용자 대상 이벤트를 기록한다.

RPC 반환값은 저장한 카드 revision, 루프 상태, 질문 생성 여부다. 앱은 성공 후 today/detail/month provider를 모두 invalidate한다.

### 4.2 `delete_today_story_loop_card`

활성 커플의 오늘 본인 카드만 삭제한다.

1. 동일한 커플·날짜 lock과 카드 revision 검증을 수행한다.
2. 질문이 존재하거나 루프가 잠겼으면 거절한다.
3. 카드 행을 삭제하고 모든 artifact 경로를 cleanup 요청에 넣는다.
4. 남은 카드가 한 장이면 루프 상태를 `waiting_partner_card`로 둔다. 카드가 없으면 빈 루프 행은 삭제한다.

질문 생성 RPC와 삭제 RPC는 같은 lock을 사용하므로, 먼저 lock을 얻어 확정된 상태가 결과가 된다. 삭제가 먼저 확정되면 두 카드 조건이 성립하지 않아 질문도 생성되지 않는다.

## 5. 읽기 및 보관 정책

- `get_today_story_loop_summary`, `get_story_loop_detail`, `get_story_loop_month_summary`의 카드 순서와 preview 계약은 유지한다.
- 상세 RPC만 활성 커플일 때 scene/background 경로를 반환한다. archive access mode에서는 두 값을 `null`로 반환한다.
- Storage select policy도 archive 상태에서 `preview.png`만 허용한다.
- Flutter read repository는 홈·캘린더에 필요한 preview만 일괄 signed URL로 변환하고, 편집기는 활성 상태에서만 background/scene을 download한다.
- 커플 archive 즉시 삭제와 30일 만료 purge 함수는 `story_loop_cards`의 모든 revision artifact를 `story-cards` cleanup queue에 넣은 뒤 커플 행을 삭제한다.

## 6. Flutter 구성

### 6.1 도메인과 저장소

`features/story_loops`에 write repository, write failure, editable scene model, controller를 추가한다.

- `StoryCardScene`: background transform, normalized drawing stroke, text layer 목록
- `StoryCardDraft`: 편집 화면에서만 유지되는 임시 상태
- `StoryCardWriteRepository`: artifact upload, write RPC, 실패 artifact cleanup
- `StoryCardEditorController`: 저장 중복 방지와 provider invalidation

기존 녹음 저장소의 upload-first → RPC finalize → 실패 cleanup 패턴을 그대로 따른다.

### 6.2 편집 화면과 경로

`/home/story` 경로를 추가한다. 홈의 스토리 CTA와 위젯 진입은 이 경로로 연결한다.

- 새 카드: 앱 내부 카메라로 시작하며 텍스트 또는 그리기를 선택하면 1:1 빈 사진 영역을 가진 4:5 폴라로이드 프레임으로 진입한다.
- 수정 카드: 활성 상태에서만 scene과 background를 불러온다.
- 사진은 카메라 또는 갤러리에서 하나를 고른 뒤 중앙 채우기 상태로 시작하고 두 손가락으로만 변환한다.
- 드로잉은 기존 캐릭터 캔버스의 normalized stroke/painter 방식을 story 전용 모델로 유지한다. 펜과 지우개를 스트로크 도구 타입으로 저장하고, 지우개는 격리된 드로잉 레이어에 `BlendMode.clear`로 합성해 배경을 보존한다.
- 되돌리기는 scene의 마지막 완료 스트로크를 제거한다. 마지막 스트로크가 지우개이면 이전 펜 스트로크가 다시 렌더링되어 지운 영역이 복원된다.
- 텍스트는 위치, 배율, 회전값을 가진 레이어로 관리하며, 저장 전 개수·문자 수를 검증한다.
- scene JSON은 펜·지우개 도구와 텍스트 회전값을 추가한다. 기존 scene은 누락된 도구를 `pen`, 회전값을 `0`으로 읽는다.
- 우측 도구 모음에는 텍스트와 그리기만 두고, 사진이 없는 경우에만 기존 배경색 전환을 유지한다.
- `올리기`가 성공할 때까지 화면 내 초안만 변경한다.

## 7. 알림

`user_notification_preferences`에 `partner_story_card_enabled boolean not null default true`를 추가한다. get/update RPC, Flutter model/controller/settings UI를 함께 확장한다.

카드 알림은 `story_loop_notification_events`와 Database Webhook으로 발송한다.

- `partner_story_card_uploaded`: 수신자의 새 preference를 검사한다.

질문은 카드 이벤트와 분리한다. `dispatch-scheduled-notifications`가 커플별 설정 시각에 오늘의 질문을 배정해 `daily_question_delivery`를 발송하고, 전달 후 아직 답변하지 않은 사용자에게 `unanswered_reminder`를 한 번 발송한다. 같은 스케줄러가 자정이 지난 카드 묶음도 정리하되, 카드 정리 실패가 질문·캘린더·재시도 알림을 막지 않게 격리한다.

## 8. 단계와 커밋

1. **서버 write 기반과 접근 정책**
   - migration: immutable artifact 경로, background/텍스트 메타데이터, write RPC, 질문 생성 원자성, archive preview-only 정책, archive artifact cleanup
   - 커밋: `feat: 스토리 카드 저장과 질문 생성 write 경계 추가`

2. **스토리 카드 도메인과 저장소**
   - Flutter scene/draft/repository/controller, Storage artifact 업로드·cleanup, read model 확장
   - 커밋: `feat: 스토리 카드 편집 저장소와 초안 모델 추가`

3. **스토리 카드 편집 화면과 홈 진입**
   - 사진·드로잉·텍스트 1:1 편집기, 저장/삭제, router와 홈 CTA 연결
   - 커밋: `feat: 스토리 카드 편집과 홈 작성 흐름 추가`

4. **실제 preview 렌더링과 캘린더 연결**
   - signed preview URL, 홈·캘린더 preview 렌더링, active/archive 분기
   - 커밋: `feat: 홈과 캘린더에 스토리 카드 preview 연결`

5. **상대 카드 업로드 알림 설정**
   - preference migration/app UI, Edge Function, webhook 문서화
   - 커밋: `feat: 상대 스토리 카드 업로드 알림 추가`

6. **검증**
   - RPC 동시성·revision·잠금·archive 테스트, repository/controller/widget 테스트, analyzer와 대상 test 실행
   - 커밋: `test: 스토리 카드 저장과 잠금 흐름 검증 추가`

### 8.1 고급 편집 보완 단계와 커밋

1. **요구사항과 설계 보완**
   - 기존 9:16 편집 계약, 텍스트 회전·최대 배율, 펜 최대 굵기, 지우개·되돌리기·그리기 완료, 자르기 버튼 제거 후 배경 제스처를 문서화한다.
   - 커밋: `docs: 스토리 카드 고급 편집 요구사항과 설계 보완`

2. **동작 명세 테스트**
   - scene JSON 하위 호환, 펜·지우개 직렬화, 텍스트 회전 직렬화, 도구 노출, 되돌리기, 그리기 완료, 배경 제스처 우선순위를 테스트한다.
   - 커밋: `test: 스토리 카드 고급 편집 동작 명세 추가`

3. **고급 편집 구현**
   - scene v3 모델, 드로잉 레이어 합성, 편집 도구 상태와 UI, 텍스트 회전 및 배경 제스처를 구현하고 관련 테스트를 통과시킨다.
   - 커밋: `feat: 스토리 카드 드로잉 도구와 텍스트 회전 추가`

### 8.2 인라인 텍스트 입력과 드래그 삭제

#### 요구사항과 표준 기술 선택

- 텍스트 버튼은 캔버스 탭 대기 상태를 만들지 않고 편집 화면 내부 입력 오버레이를 즉시 연다.
- 입력 오버레이는 Flutter 표준 `TextField`, `TextEditingController`, `FocusNode`, `MediaQuery.viewInsets`를 사용한다. 별도 route, dialog, 키보드 패키지는 추가하지 않는다.
- 입력 오버레이는 반투명 검정 배경, 화면 상단 취소와 완료, 캔버스 중앙 입력 필드, 키보드 바로 위 색상 팔레트로 구성한다.
- 기본 색상은 흰색이며, 카메라 단계에서 텍스트만으로 시작하는 빈 카드는 흰색 텍스트가 보이도록 검정 캔버스를 사용한다.
- 완료 시 공백을 제거한 문자열이 비어 있지 않을 때만 중앙 좌표 `(0.5, 0.5)`에 새 텍스트 레이어를 추가한다. 기존 레이어 수와 문자 수 제한은 그대로 적용한다.
- 기존 텍스트 탭 편집과 모달 삭제는 제거한다. 텍스트 수정은 기존 레이어 삭제 후 새 레이어 생성으로만 수행한다.

#### 제스처 소유권과 포인터 전환

- `_StoryCardCanvas`의 기존 `GestureDetector.onScaleStart/onScaleUpdate`와 Flutter `ScaleGestureRecognizer`를 유지한다.
- 텍스트 위에서 시작한 포인터가 하나라도 있으면 해당 텍스트 id를 마지막 포인터가 해제될 때까지 잠근다.
- Flutter scale recognizer는 포인터 구성이 바뀔 때 focal point, scale, rotation 기준을 재구성하고 새 `onScaleStart`를 전달한다. 앱은 남은 포인터가 텍스트 위에 있는지 다시 요구하지 않고 잠긴 레이어로 후속 업데이트를 전달한다.
- 이 방식으로 텍스트 위 포인터가 먼저 해제돼도 바깥쪽에 남은 한 손가락의 focal point 이동을 텍스트 위치에 계속 반영한다. 별도 커스텀 제스처 인식기는 만들지 않는다.
- 배경은 기존과 같이 텍스트 잠금이 없고 두 포인터가 활성화된 경우에만 변환한다.

#### 휴지통 드롭 판정

- 텍스트 변환이 시작되면 미리보기 경계 밖의 편집 UI 레이어에 하단 중앙 휴지통을 표시한다.
- `Draggable/DragTarget`은 scale recognizer와 별도 gesture arena를 만들기 때문에 사용하지 않는다.
- 현재 텍스트 중심은 미리보기 `RenderBox.localToGlobal`로 전역 좌표로 변환하고, 휴지통 `RenderBox`의 전역 사각형과 비교한다. 휴지통은 화면 하단 중앙에 표시하되 삭제 hit area가 미리보기 하단과 겹치도록 배치해 normalized 좌표가 `0..1`로 제한된 텍스트도 도달할 수 있게 한다.
- 텍스트 중심이 삭제 영역 안에 있으면 휴지통 활성 색상과 크기를 갱신한다. 마지막 포인터 해제 시 활성 상태이면 해당 레이어를 제거하고, 아니면 현재 transform을 유지한다.
- 입력 오버레이와 휴지통은 `_previewKey`가 가리키는 `RepaintBoundary` 밖에 두어 preview PNG에 포함되지 않게 한다.

#### 뒤로가기와 수명주기

- 입력 오버레이가 열려 있을 때 편집 화면 뒤로가기는 먼저 입력을 취소하고 controller와 focus를 정리한다. 카드 폐기 확인은 열지 않는다.
- 입력 완료와 취소 시 키보드 포커스를 해제한 뒤 오버레이를 제거한다.
- 단순히 입력 오버레이를 열었다 닫는 동작은 draft를 변경하지 않으며 `hasUnsavedChanges`를 바꾸지 않는다.
- 오버레이 표시 여부, 입력 controller, focus, 선택 중 색상, 휴지통 활성 여부는 Scene이나 `StoryCardEditorSession`이 아닌 화면의 일시적 UI 상태로 관리한다.

#### 구현 단계와 커밋

1. **요구사항과 설계 보완**
   - 인라인 입력, 색상 팔레트, 탭 편집 제거, 드래그 삭제, 포인터 전환 규칙을 문서화한다.
   - 커밋: `docs: 스토리 카드 텍스트 입력과 삭제 UX 설계`
2. **동작 명세 테스트**
   - 모달 미사용, 즉시 포커스, 색상 적용, 중앙 생성, 취소, 탭 편집 제거, 휴지통 상태와 삭제, 남은 포인터 이동을 widget test로 고정한다.
   - 커밋: `test: 스토리 카드 인라인 텍스트 편집 동작 명세 추가`
3. **인라인 텍스트 편집 구현**
   - 표준 입력 오버레이, 휴지통 충돌 판정, 기존 scale gesture의 포인터 전환 허용을 구현한다.
   - 커밋: `feat: 스토리 카드 인라인 텍스트 편집과 드래그 삭제 추가`

## 9. 설계 검토 결과

- 기존 fixed path는 잠금 경쟁에서 확정 preview를 덮어쓸 수 있어 revision별 immutable path로 교체한다.
- 질문 선택은 기존 curated 순환 로직을 유지하되, 커플별 설정 시각에 카드와 무관하게 배정한다.
- 카드 쓰기와 질문 배정은 서로 다른 트랜잭션 경계를 사용해 한쪽의 실패나 지연이 다른 기능을 막지 않는다.
- 기존 질문 read·answer RPC의 응답 계약은 유지하면서 `daily_questions.story_loop_id` 의존성은 제거한다.
- 지우개 스트로크를 배경과 같은 layer에 그리면 사진까지 투명해지므로, 배경을 먼저 렌더링한 뒤 드로잉만 별도 layer에 합성한다.
- 별도 자르기 버튼을 제거하면 텍스트 선택 후 배경 조정으로 돌아갈 경로가 사라지므로, 배경 두 손가락 제스처의 활성 조건을 버튼 선택 상태와 분리한다.
- scene 스키마 확장은 기존 저장 카드 편집을 깨지 않도록 누락 필드 기본값을 정의하고 버전을 3으로 올린다.
- 지우개만 사용한 빈 카드는 콘텐츠로 간주하지 않도록 `hasDrawing`은 펜 스트로크 존재 여부를 기준으로 판단한다.
- 텍스트 입력은 Flutter의 표준 입력·포커스·IME inset API만으로 요구사항을 충족하므로 새 패키지나 별도 route를 추가하지 않는다.
- Flutter `ScaleGestureRecognizer`가 포인터 구성 변경을 이미 재구성하므로 커스텀 recognizer를 만들지 않고, 앱의 후속 업데이트 차단 조건만 제거한다.
- `Draggable/DragTarget`은 기존 scale gesture와 경쟁하므로 사용하지 않고, 잠긴 텍스트 transform과 하단 삭제 영역의 기하학적 충돌만 계산한다.
- 텍스트 중심 좌표가 캔버스 경계로 clamp되는 현재 규칙을 유지하면서 삭제할 수 있도록 휴지통 hit area를 캔버스 하단과 겹치게 한다.
- 입력 오버레이와 휴지통 상태는 저장 Scene과 편집 변경 감지에서 제외해 취소만으로 폐기 확인이 발생하지 않게 한다.

## 10. 폴라로이드 카드 전환

### 10.1 결과물 구조

- 새 카드의 전체 결과물은 세로형 4:5 폴라로이드 프레임이며 preview 기준 크기는 800x1000으로 고정한다.
- 프레임 내부에는 좌우·상단 여백을 둔 1:1 사진 영역과 그 아래 고정 문구 영역을 둔다. 구체적인 여백은 하나의 공통 layout 계산 객체에서 편집기와 painter가 공유한다.
- 사진은 1:1 영역 안에서만 클립한다. 배경 변환의 scale과 offset은 기존 normalized 값을 유지하되 cover 기준 크기를 전체 카드가 아니라 사진 영역으로 계산한다.
- 캔버스 배경색은 사진이 없는 카드의 1:1 영역에 적용한다. 폴라로이드 외곽 프레임은 고정된 밝은 색을 사용한다.
- 고정 문구를 사진과 함께 기본 레이어에 렌더링한 뒤 드로잉과 자유 텍스트를 올린다. 사용자는 프레임과 문구 위에도 그림을 그리거나 자유 텍스트를 배치할 수 있다.

### 10.2 고정 문구 모델과 입력

- `StoryCardScene`을 version 4로 올리고 nullable `caption`을 추가한다. version 1~3 또는 필드가 없는 scene은 문구가 없는 것으로 읽는다.
- 문구는 trim 후 빈 문자열이면 `null`로 정규화한다. 최대 50 grapheme cluster와 최대 2줄을 검증한다.
- 문구는 자유 텍스트의 10개 레이어·5,000자 제한과 별도이며 `hasText`, `textLayerCount`, `textCharacterCount` 메타데이터에 포함하지 않는다.
- 사진, 드로잉, 자유 텍스트가 없는 문구 단독 카드는 기존 빈 카드 판정을 통과하지 못한다. 따라서 서버 write RPC와 DB 메타데이터 계약은 변경하지 않는다.
- 우측 도구 모음에 고정 문구 입력 동작을 추가한다. 입력은 별도 route나 dialog 없이 편집 화면 내부 오버레이로 제공하고, 기존 문구를 초기값으로 사용한다.
- 문구 입력은 색상 팔레트를 제공하지 않으며 최대 50자와 2줄을 넘지 못하게 한다. 완료 시 scene을 갱신하고, 빈 값 완료는 기존 문구를 제거한다.
- 문구 스타일은 프레임 대비가 확보되는 고정 색상, 중앙 정렬, 고정 글꼴로 유지한다. 렌더링 결과가 두 줄을 넘는 입력은 완료 전에 차단한다.

### 10.3 편집 제스처와 preview

- 드로잉 좌표와 자유 텍스트 좌표는 계속 전체 4:5 프레임에 정규화한다. 기존 이동·확대·축소·회전·휴지통 동작을 유지한다.
- 사진의 두 손가락 제스처는 기존 소유권 규칙을 유지하고 변환 결과만 1:1 사진 영역에 적용한다.
- 사진 이동 offset은 전체 프레임이 아니라 공통 layout이 계산한 1:1 사진 영역의 폭과 높이로 정규화한다. 같은 장면이 화면 크기와 preview 해상도에 관계없이 동일하게 렌더링되어야 한다.
- `_StoryCardPainter`는 프레임, 사진 영역 배경, 클립된 사진, 고정 문구, 드로잉 순서로 그린다. 자유 텍스트 widget은 기존처럼 painter 위에 둔다.
- `_previewKey`의 `RepaintBoundary`는 전체 폴라로이드 프레임을 감싸며 800x1000 PNG를 생성한다. 입력 오버레이와 편집 도구는 preview에 포함하지 않는다.
- 홈, 캘린더 상세, 월간 셀은 공통 4:5 결과 비율을 사용하고 `BoxFit.contain`으로 preview를 자르지 않는다.
- 홈과 캘린더 상세의 업로드 시각 및 콘텐츠 종류 배지는 하단 문구 영역을 가리지 않도록 사진 영역 상단에 배치한다. preview 자체에 포함된 폴라로이드 프레임 위에 별도 색상 프레임을 중복해서 만들지 않는다.
- 기존 저장 preview는 변환하지 않는다. 기존 scene을 다시 저장하면 version 4 폴라로이드 preview로 갱신한다.

### 10.4 설계 검토 결과

- 기존 `storyCardCanvasAspectRatio`는 편집기, 홈, 캘린더 상세, 월간 셀이 함께 사용하므로 단순히 사진 비율인 1로 바꾸면 하단 문구 영역이 사라진다. 전체 프레임 비율 4:5와 사진 영역 비율 1:1을 별도 상수와 공통 layout으로 분리한다.
- 기존 painter는 cover와 offset을 전체 캔버스 기준으로 계산하므로 사진 영역 `Rect`를 기준으로 다시 계산해야 한다. 드로잉과 자유 텍스트의 normalized 좌표는 전체 프레임 기준을 유지한다.
- 고정 문구를 별도 widget으로 painter 위에 두면 드로잉이 문구 밑으로 들어간다. 사용자가 폴라로이드 위에 그린다는 요구를 보장하기 위해 문구를 드로잉보다 먼저 painter에서 렌더링한다.
- 기존 업로드 시각 배지는 카드 우하단을 점유하므로 문구를 가린다. 배지를 사진 영역 상단으로 옮기고 월간 셀을 포함한 모든 조회 표면에서 4:5 비율을 검증한다.
- 고정 문구는 질문 생성이나 카드 유효성에 관여하지 않는 표현 메타데이터이므로 scene에만 저장한다. 기존 write RPC, Storage 경로, 질문 생성 트랜잭션은 변경하지 않는다.
- 기존 scene은 caption 필드가 없어도 읽을 수 있게 하되, 다시 저장할 때만 version 4와 새 preview를 생성한다. 별도 데이터 마이그레이션은 수행하지 않는다.

### 10.5 구현 단계와 커밋

1. **요구사항과 설계 보완**
   - 4:5 프레임, 1:1 사진 영역, 고정 문구, 전체 프레임 편집 좌표와 호환 범위를 문서화한다.
   - 커밋: `docs: 폴라로이드 스토리 카드 요구사항과 설계 추가`
2. **동작 명세 테스트**
   - scene v4 문구 직렬화, 4:5 preview, 1:1 사진 클립, 문구 입력 제한, 전체 프레임 드로잉·텍스트 배치를 테스트한다.
   - 커밋: `test: 폴라로이드 스토리 카드 동작 명세 추가`
3. **폴라로이드 편집 구현**
   - 공통 layout, scene 문구, painter, 입력 오버레이, 조회 표면 비율을 구현한다.
   - 커밋: `feat: 폴라로이드 스토리 카드와 짧은 문구 추가`
4. **두 번째 카드 저장 결함 수정**
   - 두 번째 카드의 질문 생성 분기를 재현하는 증거를 확보한 뒤 원인별 회귀 테스트와 최소 수정만 적용한다.
   - 커밋: `fix: 두 번째 스토리 카드 저장 흐름 복구`

## 11. 촬영 격자·셀카 방향·사진 정렬 보완

확정일: 2026-12-01

### 11.1 촬영 격자

- 촬영 화면의 상단 격자 버튼으로 3×3 격자를 켜고 끈다. 격자는 현재 카드 종류나 사진 칸의 촬영 안내 프레임 내부에만 표시한다.
- 기본은 꺼짐이며, `StoryCardCameraPreferenceStore`를 통해 기기에 마지막 선택을 저장한다. 앱을 다시 열거나 다른 사진 칸을 촬영할 때도 복원한다.
- 설정 읽기와 쓰기 중에는 버튼을 비활성화한다. 저장 실패 시 이전 선택을 복원하고 실패를 알린다.
- 격자는 카메라 미리보기 위에만 그린다. 사진 조정 화면, 카드 편집 캔버스, 촬영 이미지, 저장 preview에는 포함하지 않는다.

### 11.2 셀카 저장 방향

- 전면 촬영은 미리보기와 같은 좌우 방향으로 저장한다. 후면 촬영과 갤러리 이미지는 기존 방향을 유지한다.
- 촬영 시점의 렌즈 방향을 읽어 `StoryCardCameraSelection.mirrorHorizontally`로 전달한다. 갤러리 경로의 기본값은 `false`다.
- `StoryCardImageNormalizer`는 EXIF 방향을 먼저 보정한 다음 요청된 경우 이미지 픽셀을 좌우 반전한다.
- 캐릭터 효과는 반전된 얼굴 좌표와 회전각을 사용하되, 미리보기에서 정한 캐릭터 부착 방향을 유지한다. 캐릭터 이미지는 배경 반전 후 합성한다.
- 저장된 카드나 기존 scene을 일괄 반전하지 않는다. 기존 저장 형식과 필터 상태는 유지한다.

### 11.3 사진 크기와 중앙 정렬 스냅

- 사진 조정 화면에서 폭·높이 맞춤 및 가로·세로 중앙 정렬을 지원한다. 기존 직각 회전 스냅도 유지한다.
- 크기 맞춤은 이미지의 cover 기준 크기와 회전 후 화면상 경계 크기로 계산한다. `scale = 1`만을 맞춤 기준으로 사용하지 않는다.
- 크기 스냅은 확대·축소 제스처에서만 적용한다. 한 손가락 이동으로 배율을 바꾸지 않는다.
- `StoryCardPhotoSnapController`는 화면상의 차이가 8 논리 픽셀 이내이면 붙이고 14 논리 픽셀을 넘으면 해제한다. 각 중앙 정렬 축의 잠금은 독립적으로 관리한다.
- 폭·높이 맞춤에는 프레임의 해당 가장자리, 중앙 정렬에는 해당 중앙선을 표시한다. 스냅 진입 시 진동 피드백을 주고 제스처 종료·초기화 시 잠금과 안내 상태를 정리한다.
- 최종 결과는 기존 `StoryCardBackgroundTransform`에 저장한다. scene 스키마나 사진별 필터 저장 계약은 변경하지 않는다.

### 11.4 이번 구현 범위와 검증

- 필터는 기존 종류를 유지하며 시각적 차이를 강화하는 방향만 합의했다. 구체적인 필터 요구사항 분석과 구현은 후속 작업이다.
- 촬영 안내 프레임과 카드 이미지 구도의 일치, 신규 촬영 결과를 버린 뒤 카메라로 돌아가는 동작은 이번 세 기능 변경에 포함하지 않는다.
- 격자 기본값·선택 복원·저장 실패, 전면·후면 촬영 구분, EXIF 보정 순서, 캐릭터 합성 좌표, 스냅 진입·유지·해제와 기존 사진 제스처를 자동 테스트한다.
- Android·iOS 실기기에서 전면 미리보기와 저장 결과의 최종 방향, 격자 복원, 스냅 진동을 추가 확인한다.
