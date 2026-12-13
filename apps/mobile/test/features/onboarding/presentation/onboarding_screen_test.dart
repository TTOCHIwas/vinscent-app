// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_action_button.dart';
import 'package:vinscent/core/presentation/widgets/app_action_tone.dart';
import 'package:vinscent/features/onboarding/presentation/onboarding_screen.dart';

void main() {
  testWidgets('프로필을 만들기 전에도 삭제 안내를 열고 입력을 유지할 수 있다', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OnboardingScreen())),
    );
    await tester.enterText(find.byType(CupertinoTextField), '또치');
    await tester.tap(find.text('계정 관리'));
    await tester.pumpAndSettle();
    expect(find.text('다른 계정으로 로그인'), findsOneWidget);
    await tester.tap(find.text('계정 삭제'));
    await tester.pumpAndSettle();
    expect(find.textContaining('저장된 정보'), findsOneWidget);
    await tester.tap(find.byKey(const Key('app-confirmation-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('또치'), findsOneWidget);
  });

  testWidgets('presents nickname as the first focused setup step', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OnboardingScreen())),
    );

    expect(find.text('어떻게 불러주면 될까?'), findsOneWidget);
    expect(find.text('다음'), findsOneWidget);
    expect(find.byKey(const Key('app-setup-step-1')), findsOneWidget);
    expect(
      tester.widget<AppActionButton>(find.byType(AppActionButton)).tone,
      AppActionTone.brand,
    );

    final textField = tester.widget<CupertinoTextField>(
      find.byType(CupertinoTextField),
    );
    expect(textField.placeholder, '닉네임');
    expect(textField.decoration?.border, isNotNull);
  });

  testWidgets('explains the birthday calendar purpose on the second step', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OnboardingScreen())),
    );

    await tester.enterText(find.byType(CupertinoTextField), '또치');
    await tester.pump();
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();

    expect(find.text('계정 관리').hitTestable(), findsOneWidget);
    expect(find.text('생일은 언제야?'), findsOneWidget);
    expect(find.text('생일은 둘의 캘린더에 기본 일정으로 표시돼'), findsOneWidget);
    expect(find.text('완료'), findsOneWidget);
    expect(
      find.byKey(const Key('onboarding-birth-date-field')),
      findsOneWidget,
    );
  });

  testWidgets('does not overflow with large text on a compact screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.6),
            ),
            child: const OnboardingScreen(),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('다음'), findsOneWidget);
  });
}
