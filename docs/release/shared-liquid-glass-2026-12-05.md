# 공통 GPU 글래스 통합

## 구현

서비스의 `AppGlassSurface`가 `liquid_glass_renderer` 1.0.0-dev.3를 사용한다.
하단 독, 일정 입력, 하단 시트, 모달, 색상 선택, 그림 도구와 카드 편집 선택 표시는
이 컴포넌트를 재사용한다. 화면별 굴절·테두리·재질 셰이더는 추가하지 않는다.
기존 `shaders/app_glass.frag`는 제거했다. 사진 필터인 `story_card_film.frag`는 유지한다.

기본 재질은 regular이며 밝기는 기존 호출자가 전달한다. 이동하는 선택 표시는 clear를
사용한다. 두 재질의 광학·색상 설정은 공통 컴포넌트에서만 선택한다. 독의 눌림 피드백,
선택 이동 스프링, 버튼 동작·터치 영역과 카드 비율은 유지한다.

GPU 환경에서는 `LiquidGlassCapture`로 각 표면 주변의 필요한 영역만 캡처한다.
고대비 환경은 기존 밝기별 불투명 표면을 사용하고 GPU 효과를 만들지 않는다.
Impeller 또는 Flutter GPU 미지원 환경은 패키지의 대체 재질로 동작한다.
첫 프레임 이후 재질 리소스를 미리 준비하며 백그라운드 녹음 엔트리에서는 실행하지 않는다.

한 줄 선택기의 바탕은 글래스가 아닌 60% 불투명의 중립 색상이다. 사진 투과를 높이면서
밝은 배경에서도 읽히도록 선택기 글자·아이콘은 흰색으로 유지한다. 색상 팔레트와 실제
카드 색·그림·사진에는 재질을 씌우지 않는다.

## SDK와 호환성

- Flutter 3.50.2 / Dart 3.14.2. 렌더러는 고정 버전을 사용한다.
- Gradle 9.5.0 / AGP 9.3.1 / Kotlin 2.4.20.
- Gradle·릴리스 Lint 실행 JDK는 로컬과 CI 모두 21로 맞춘다.
  Java·Kotlin 컴파일 대상은 기존 JVM 17을 유지한다.
- 로컬 wrapper, CI, Android·iOS 릴리스 및 iOS Pod 잠금 갱신 경로의 SDK 핀을 맞춘다.
- Android Manifest와 iOS Info.plist에서 Flutter GPU를 활성화한다.
- 기존 Material/Cupertino 라이브러리와 패키지 타입의 호환성을 유지한다. 새 SDK의
  사용 중단 안내만 해당 import와 localization 사용 지점에서 제외한다.
  전체 파일·진단을 포괄적으로 숨기는 설정은 추가하지 않는다.
- 새 Dart 초기화 문법 제안은 동일 필드를 직접 초기화하는 형태로 정리했다.
- 새 비동기 진단이 발견한 반환 경로 7곳에 `await`를 적용해 기존 catch가 비동기 실패도
  처리하도록 했다. 캘린더·카드 미리보기 서명 URL, 커플 갱신과 위젯 캐시 경로가 해당한다.
- 새 SDK의 ListTile 경계 검사에 맞춰 일정 기본 폼에 투명 Material 경계를 둔다.
  안전 상태 갱신 테스트는 고정 250ms 대기 대신 실제 갱신 완료를 기다린다.

SDK가 향후 Built-in Kotlin 이전을 요구한다는 외부 플러그인 경고는 남아 있다.
현재 고정 버전으로 빌드하며 개별 플러그인의 기능을 임의로 교체하지 않았다.
Windows의 사진 필터 셰이더 조기 반환 경고는 기존 필터에 해당하며 이번 Android
공통 글래스 통합과는 별개다.

첫 원격 릴리스에서 `camera_android_camerax:lintVitalAnalyzeRelease`의
`JavaDocParser.parseDataItem`이 `List.removeLast()` 호출로 실패했다.
이 메서드는 [Java 21 API](https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/util/List.html#removeLast())이며
CI의 JDK 17에는 없었다. CI 실행 JDK를 로컬 성공 환경과 같은 21로 맞추며,
Lint 검사는 유지한다. 실행 JDK와 컴파일 대상은
[서로 다른 설정](https://developer.android.com/build/jdks)이므로 앱의 JVM 17 대상과
최소 Android API 24는 변경하지 않는다.

## 검증

- Flutter 단위·위젯 테스트 1,603개 통과, 기존 Supabase 테스트 설정 의존 항목 1개 건너뜀.
- Flutter 정적 분석 무오류.
- Android 네이티브 단위 테스트 통과.
- Java 21에서 카메라 플러그인 릴리스 Lint를 캐시 재사용 없이 재실행해 통과.
- 릴리스 계약 Node 테스트 77개 통과.
- 실제 태블릿에서 서비스 main의 Firebase·위젯 초기화와 로그인 화면 시작 검증 통과.
- 같은 태블릿에서 실제 공통 컴포넌트의 GPU 렌더링, 독 이동, 도구 선택,
  한글 입력·키보드 닫기, 시트·모달·색상 선택창 열기와 닫기 검증 통과.

별도 시제품에서 측정한 헤더 결과는 실제 서비스 전체의 성능 측정으로 취급하지 않는다.
실기기 상호작용 검증은 통과했으며 서비스 전체의 프레임 시간·전력은 별도 측정 대상이다.
디버그의 독립 캡처 경고는 레이어 수를 세며 ROI 적용 여부와 실제 복사 면적을 측정하지
않는다. 경고에 포함된 전력 예시는 이 기기의 측정값이 아니다. iOS 네이티브 빌드·기기
검증은 Windows에서 수행한 것으로 보고하지 않는다.

## 배포 범위

2026-12-05 연결된 iPlay50 mini Pro(Android 13)에 현재 서비스 환경 설정으로 빌드한
설치 검증용 profile APK `1.0.0 (2026120506)`을 업데이트 설치했다. 실제 서비스
패키지 `com.vinscent.vinscent`의 실행과 로그인 화면을 확인했다. 기존 계정 데이터는
삭제하지 않았으며 이 기기에 로그인 세션이 없어 로그인 이후 화면은 위의 공통
컴포넌트 통합 테스트로 검증했다. 설치 APK SHA-256은
`9cad101c0b2b9e5fc679c6f90870fe386a4e0f1501298b9a03ffb2697f9c5506`이다.

Android의 기존 배포 계약은 원격 main의 정확한 SHA, 서명, 16KB 페이지 지원,
권한 목록과 백엔드 환경을 검증한 후 Google Play 내부 테스트에 올리는 방식이다.
백엔드와 데이터베이스는 이번 UI 작업으로 변경·배포하지 않는다. 로컬 SQL 조각,
실험 앱·임시 파일·기기 산출물은 서비스 소스 커밋에서 제외한다.
