import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vinscent/core/drawing/widgets/app_drawing_canvas.dart';
import 'package:vinscent/features/auth/application/social_login_controller.dart';
import 'package:vinscent/features/auth/application/social_login_state.dart';
import 'package:vinscent/features/auth/data/social_auth_failure.dart';
import 'package:vinscent/features/auth/presentation/login_screen.dart';
import 'package:vinscent/features/auth/presentation/widgets/login_drawing_pad.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Gaegu');
    font.addFont(rootBundle.load('assets/fonts/Gaegu-Bold.ttf'));
    await font.load();
    final bodyFont = FontLoader('Pretendard');
    bodyFont.addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'));
    await bodyFont.load();
  });

  testWidgets('keeps the intro logo centered and draws over the brand', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
    final canvas = find.byType(AppDrawingCanvas);
    final logo = find.byType(SvgPicture);
    expect(tester.getSize(logo), const Size(128, 128));
    expect(tester.getCenter(logo), tester.getCenter(canvas));
    expect(find.text('단짠'), findsOneWidget);
    expect(find.text('그릴수록 우리답게, 나눌수록 가깝게'), findsOneWidget);
    final logoStyle = tester.widget<Text>(find.text('단짠')).style!;
    expect(logoStyle.fontFamily, 'Gaegu');
    expect(logoStyle.fontWeight, FontWeight.w700);
    final copyStyle = tester
        .widget<Text>(find.text('그릴수록 우리답게, 나눌수록 가깝게'))
        .style!;
    expect(copyStyle.fontFamily, 'Pretendard');
    expect(copyStyle.fontWeight, FontWeight.w400);

    await tester.dragFrom(
      tester.getCenter(logo),
      tester.getCenter(find.text('단짠')) - tester.getCenter(logo),
    );
    await tester.pump();
    await tester.tapAt(tester.getCenter(find.text('여기, 네 마음대로 그려봐!')));
    await tester.pump();
    expect(tester.widget<AppDrawingCanvas>(canvas).strokes, hasLength(2));
    expect(
      tester.widget<AppDrawingCanvas>(canvas).strokes.first.color,
      Colors.black,
    );
  });

  testWidgets('draws locally and undoes one stroke at a time', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
    expect(find.text('여기, 네 마음대로 그려봐!'), findsOneWidget);
    final undo = find.widgetWithIcon(IconButton, Icons.undo);
    expect(tester.widget<IconButton>(undo).onPressed, isNull);

    final canvas = find.byType(AppDrawingCanvas);
    final rect = tester.getRect(canvas);
    await tester.dragFrom(
      rect.topLeft + const Offset(20, 20),
      const Offset(60, 70),
    );
    await tester.pump();
    await tester.tapAt(rect.bottomRight - const Offset(20, 20));
    await tester.pump();

    expect(tester.widget<AppDrawingCanvas>(canvas).strokes, hasLength(2));
    await tester.tap(undo);
    await tester.pump();
    expect(tester.widget<AppDrawingCanvas>(canvas).strokes, hasLength(1));
    await tester.tap(undo);
    await tester.pump();
    expect(tester.widget<AppDrawingCanvas>(canvas).strokes, isEmpty);
    expect(tester.widget<IconButton>(undo).onPressed, isNull);
  });

  testWidgets('discards drawings when the login screen is disposed', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
    await tester.tapAt(tester.getCenter(find.byType(AppDrawingCanvas)));
    await tester.pump();
    expect(
      tester.widget<AppDrawingCanvas>(find.byType(AppDrawingCanvas)).strokes,
      hasLength(1),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
    expect(
      tester.widget<AppDrawingCanvas>(find.byType(AppDrawingCanvas)).strokes,
      isEmpty,
    );
  });

  testWidgets(
    'drawing does not interfere with sign-in or reset on its rebuild',
    (tester) async {
      final controller = _LoginController();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            socialLoginControllerProvider.overrideWith(() => controller),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      final canvas = find.byType(AppDrawingCanvas);
      await tester.tapAt(tester.getCenter(canvas));
      await tester.pump();
      expect(controller.kakaoCalls, 0);
      await tester.tap(find.text('카카오 로그인'));
      await tester.pump();
      expect(controller.kakaoCalls, 1);
      expect(tester.widget<AppDrawingCanvas>(canvas).strokes, hasLength(1));
      expect(find.byType(LoginDrawingPad), findsOneWidget);
    },
  );

  for (final size in [
    const Size(320, 480),
    const Size(640, 360),
    const Size(390, 844),
  ]) {
    testWidgets('keeps canvas and iOS login buttons usable at $size', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const LoginScreen(),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(AppDrawingCanvas)).height,
          greaterThan(0),
        );
        expect(find.text('카카오 로그인').hitTestable(), findsOneWidget);
        expect(find.text('Apple로 로그인').hitTestable(), findsOneWidget);
        expect(
          tester.getRect(find.text('단짠')).bottom,
          lessThan(tester.getRect(find.text('카카오 로그인')).top),
        );
        expect(
          tester.getRect(find.text('그릴수록 우리답게, 나눌수록 가깝게')).bottom,
          lessThan(tester.getRect(find.text('카카오 로그인')).top),
        );
        if (size.height == 844) {
          expect(tester.widget<Text>(find.text('단짠')).style!.fontSize, 64);
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  testWidgets('shows only the safe session diagnostic code', (tester) async {
    final controller = _LoginController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialLoginControllerProvider.overrideWith(() => controller),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    controller.failSession();
    await tester.pump();
    expect(find.text('로그인 세션 생성에 실패했습니다. (A-403)'), findsOneWidget);
    expect(find.textContaining('private'), findsNothing);
  });

  testWidgets('explains signup restrictions without exposing server details', (
    tester,
  ) async {
    final controller = _LoginController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialLoginControllerProvider.overrideWith(() => controller),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    controller.failSession('A-SIGNUP');
    await tester.pump();
    expect(
      find.text('현재 신규 가입이 제한되어 있어요. 기존에 가입한 방법으로 로그인해 주세요. (A-SIGNUP)'),
      findsOneWidget,
    );
    expect(find.textContaining('private'), findsNothing);
  });

  testWidgets('hides Apple sign-in on Android', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      expect(find.text('카카오 로그인'), findsOneWidget);
      expect(find.text('Apple로 로그인'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('shows Apple sign-in on iOS', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: LoginScreen())),
      );

      expect(find.text('카카오 로그인'), findsOneWidget);
      expect(find.text('Apple로 로그인'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

class _LoginController extends SocialLoginController {
  var kakaoCalls = 0;

  void failSession([String code = 'A-403']) {
    state = SocialLoginState.idle(
      failure: SocialAuthFailure(
        SocialAuthFailureReason.supabaseSessionFailed,
        diagnosticCode: code,
        message: 'private',
      ),
    );
  }

  @override
  Future<void> signInWithKakao() async {
    kakaoCalls++;
    state = const SocialLoginState.signingIn(SocialAuthProvider.kakao);
  }
}
