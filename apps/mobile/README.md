# vinscent mobile

Flutter 모바일 앱 프로젝트다.

글래스의 굴절·색상 반응·테두리는 `AppGlassStyle`에서 관리한다.
`liquid_glass_renderer` 1.0.0-dev.3의 기본 재질을 사용하고 선택 표시에는 투명 재질을 쓴다.
일반 표면은 `AppGlassSurface`로 합성한다. 하단 시트와 대화상자는 GPU가 준비되면
`AppLiveModalGlass`로 합성 영역의 크기를 유지하면서 현재 위치의 배경을 매 프레임 참조한다.
고대비 환경은 불투명 표면을 사용하며, GPU 미지원 환경은 패키지의 대체 재질을 사용한다.

시트와 대화상자는 각각 `showAppGlassBottomSheet`와 `showAppGlassDialog`를 사용한다.
확인창은 `showAppConfirmationDialog`를 사용한다. 화면별로 배경을 저장하거나
합성 방식을 지정할 필요가 없다.

Flutter SDK는 `3.50.2`로 고정한다. Windows 로컬 SDK는 기존 SDK를 보존한
`.toolchains/flutter-glass-sdk`에 두고, CI와 Android·iOS 릴리스도 같은 버전을 사용한다.
기존 Material/Cupertino 타입과 외부 패키지 호환성을 유지하기 위해 이전 SDK 라이브러리의
사용 중단 안내만 해당 import와 localization 지점에서 한정해 제외한다. 라이브러리를
전체 교체하는 마이그레이션은 하지 않는다.

SDK가 없다면 저장소 루트에서 준비한다.

```powershell
git clone --depth 1 --branch 3.50.2 https://github.com/flutter/flutter.git .toolchains/flutter-glass-sdk
```

## 로컬 실행 규칙

- `apps/mobile` 안에서는 항상 `.\flutterw.cmd`를 사용한다.
- `D:\vinscent\.toolchains\flutter\bin\flutter.bat`를 직접 호출하지 않는다.
- Pub cache 경로가 섞였는지 확인할 때는 루트 검증 스크립트를 실행한다.

## 기본 명령어

```bash
cd apps/mobile
.\flutterw.cmd pub get
.\flutterw.cmd analyze
..\..\scripts\verify_flutter_cache.cmd
```

앱 실행 예시:

```powershell
cd apps/mobile
Copy-Item .env.example .env
.\flutterw.cmd run --dart-define-from-file=.env
```

Android 실기기 또는 실행 중인 에뮬레이터를 포함한 전체 로컬 검증:

```powershell
cd ..\..
.\scripts\verify_mobile_local.ps1
.\scripts\verify_mobile_local.ps1 -DeviceId <device-id>
```

상세 개발 환경 설명은 [docs/development-setup.md](../../docs/development-setup.md)를 따른다.
