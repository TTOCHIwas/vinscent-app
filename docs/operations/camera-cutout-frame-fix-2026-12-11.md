# 컷아웃 기기 촬영 프레임 수정 — 2026-12-11

## 현상과 원인

연결된 Galaxy S24(SM-S921N, R3CX30C6CAP)의 일반 앱 2026121104에서 재현했다.
1080×2340 세로 화면의 촬영 프레임이 왼쪽에 붙고 폭 약 724px만 사용했다.
프레임 선택창을 닫아도 동일했다.

호출 경로는 StoryCardEditorScreen._buildCameraStage → StoryCardCameraStage.build →
guideRegion → StoryCardCameraLayout.previewRect → 촬영 프레임 및 프레이밍 변환이다.

카메라 화면이 displayFeatures가 하나라도 있으면 분할 영역 경로를 선택했다.
S24의 상단 카메라 구멍(cutout)도 여기에 포함됐다. 세로에서는 panes가 null이므로
전체 폭에서 오른쪽 136dp를 제외하는 대체 경로로 들어갔다.
411dp 화면에서 약 275dp만 남아 실제 관찰된 약 724px 폭과 일치했다.

이전 수정은 previewRect 함수의 크기·중앙 계산을 고쳤지만, 호출자가 전달하는
잘못된 availableRegion을 놓쳤다. 기존 위젯 테스트는 컷아웃을 전달하지 않았고
실기기 검증도 컷아웃이 없는 태블릿으로 실행했으므로 이 조건을 검출하지 못했다.

## 변경 범위

- AppLandscapeLayout.hasSeparatingFeature는 기존 _separates 판별을 재사용한다.
- 경첩(hinge)과 반쯤 접힌 fold만 화면 분리로 판단한다.
- 카메라의 guideRegion과 보조 버튼 padding 분기에 이 판별을 적용했다.
- cutout·평평한 fold·상태가 불명확한 fold는 경첩용 폭 제한을 적용하지 않는다.
- 실제 경첩 회피, 카드 비율, 촬영·저장 변환, 글래스, 버튼 구성은 유지했다.

## 검증

수정 전 새 컷아웃·평평한 fold 테스트 네 개가 세로·가로 모두 실패했다.
수정 후 레이아웃·카메라 화면·촬영 변환 관련 테스트 80개가 통과했다.
최종 flutter analyze는 No issues found였다.
일반 앱 profile APK 빌드는 79.5초, 별도 실기기 검증 APK는 57.6초에 성공했다.
독립 Flutter 리뷰 결과는 APPROVE, 확인된 지적 사항 0건이다.

실제 S24의 MediaQuery에 cutout이 존재하는지 확인하는 통합 테스트를 실행했다.
사진·폴라로이드·네컷·세로 네컷 모두 안전 영역 안의 최대 크기·중앙 정렬,
선택창 닫기 전후 동일 좌표 검사가 통과했다. ADB 실제 화면 캡처에서도
사진 프레임이 1080px 전체 폭으로 중앙에 배치되는 것을 확인했다.

검증은 com.vinscent.vinscent.motiontest에서 실행했다. 일반 앱은 설치·제거·초기화하지 않았다.
일반 앱의 appId 10611, 버전 2026121104, 최초 설치 시각 2026-12-06 02:25:44,
업데이트 시각 2026-12-11 21:02:28은 유지됐다. 검증 뒤 일반 앱으로 복귀했다.
기기 화면과 컴퓨터는 끄지 않았다. 사진은 촬영·저장하지 않았다.

로그: `.codex-temp/camera-cutout-fix-20261211/`

- `red.log`, `tests.log`, `analyze-final.log`
- `build-main.log`, `build-native.log`, `native.log`
- `main-identity-before.txt`, `main-identity-after.txt`

실제 캡처: `artifacts/android/camera-cutout-fix-2026121105/actual-s24-after.png`

## 설치 산출물

일반 앱 APK: `artifacts/android/camera-cutout-fix-2026121105/app-profile.apk`

- 패키지: com.vinscent.vinscent
- 버전: 1.0.0 / 2026121105, arm64-v8a
- SHA256: 6AB079332B61EAE3F886256331F391C6000251DE7A90F9855EFF44A297927D4D
- 기존 app-defines 설정 SHA256 유지:
  33943A813C9AF2043A15E356516AAC56952876DD103E1E00F5325A6DE2B74D8D

설치 명령은 새 일반 앱 APK를 가리키며 S24 연결 상태에서 -CheckOnly 검증을 통과했다.
기존 앱을 유지한 업데이트 설치 명령:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\vinscent\scripts\install_android_preview.ps1"
```

커밋:

- b2527f40 fix: 컷아웃 기기 촬영 프레임 중앙 정렬
- 8b3cea30 test: 컷아웃 실기기 촬영 프레임 검증
