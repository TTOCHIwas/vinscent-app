// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:vinscent/features/auth/presentation/widgets/apple_login_button.dart';
import 'package:vinscent/features/auth/presentation/widgets/kakao_login_button.dart';

void main() {
  for (final scale in [1.0, 3.0]) {
    testWidgets('iOS login buttons share typography and size at scale $scale', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: SizedBox(
                  width: 256,
                  child: Column(
                    children: [
                      KakaoLoginButton(onPressed: () {}),
                      AppleLoginButton(onPressed: () {}),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        final apple = find.text('Apple로 로그인');
        final kakao = find.text('카카오 로그인');
        final style = tester.widget<Text>(apple).style!;
        final other = tester.widget<Text>(kakao).style!;
        expect(other.fontSize, closeTo(style.fontSize!, 0.01));
        expect(other.fontFamily, style.fontFamily);
        expect(
          other.fontWeight ?? FontWeight.normal,
          style.fontWeight ?? FontWeight.normal,
        );
        expect(
          tester.getSize(find.byType(AppleLoginButton)),
          const Size(256, 44),
        );
        expect(
          tester.getSize(find.byType(KakaoLoginButton)),
          const Size(256, 44),
        );
        expect(
          MediaQuery.textScalerOf(tester.element(kakao)).scale(19),
          MediaQuery.textScalerOf(tester.element(apple)).scale(19),
        );
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  testWidgets('keeps the standalone Android Kakao button unchanged', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: KakaoLoginButton(onPressed: () {})),
        ),
      );
      expect(tester.getSize(find.byType(KakaoLoginButton)).height, 56);
      expect(tester.widget<Text>(find.text('카카오 로그인')).style!.fontSize, 16);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('uses the sign_in_with_apple package button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AppleLoginButton(onPressed: () {})),
      ),
    );

    expect(find.byType(SignInWithAppleButton), findsOneWidget);
    expect(find.text('Apple로 로그인'), findsOneWidget);
  });

  testWidgets('keeps accessibility text inside a compact iPhone button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(3),
          ),
          child: Scaffold(
            body: SizedBox(
              width: 326,
              child: AppleLoginButton(onPressed: () {}),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final buttonRect = tester.getRect(find.byType(SignInWithAppleButton));
    final labelRect = tester.getRect(find.text('Apple로 로그인'));
    expect(labelRect.left, greaterThanOrEqualTo(buttonRect.left));
    expect(labelRect.right, lessThanOrEqualTo(buttonRect.right));
    expect(labelRect.top, greaterThanOrEqualTo(buttonRect.top));
    expect(labelRect.bottom, lessThanOrEqualTo(buttonRect.bottom));
    expect(
      MediaQuery.textScalerOf(tester.element(find.text('Apple로 로그인'))).scale(1),
      lessThanOrEqualTo(1.3),
    );
  });
}
