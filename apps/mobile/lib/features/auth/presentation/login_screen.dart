// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/assets/app_icons.dart';
import '../../../core/presentation/widgets/character_speech_message.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../application/apple_sign_in_availability.dart';
import '../application/social_login_controller.dart';
import '../application/social_login_state.dart';
import '../data/social_auth_failure.dart';
import 'widgets/apple_login_button.dart';
import 'widgets/kakao_login_button.dart';
import 'widgets/login_drawing_pad.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loginState = ref.watch(socialLoginControllerProvider);

    ref.listen<SocialLoginState>(socialLoginControllerProvider, (
      previous,
      next,
    ) {
      final failure = next.failure;
      if (failure == null || failure.isCancelled) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_messageFor(failure))));
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compactBrand = constraints.maxHeight < 540;
            final logoSize = compactBrand ? 80.0 : 128.0;
            final nameFontSize = compactBrand
                ? 24.0
                : constraints.maxHeight < 640
                ? 40.0
                : 64.0;
            final supportsApple = AppleSignInAvailability.isSupported;
            final horizontalButtons =
                supportsApple &&
                constraints.maxHeight < 400 &&
                constraints.maxWidth > constraints.maxHeight;
            final buttonWidth =
                (constraints.maxWidth - 64 - (horizontalButtons ? 8 : 0)) /
                (horizontalButtons ? 2 : 1);
            return Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: SizedBox.square(
                    dimension: logoSize,
                    child: SvgPicture.asset(
                      AppIcons.appIcon,
                      fit: BoxFit.contain,
                      semanticsLabel: '단짠 앱 아이콘',
                    ),
                  ),
                ),
                Positioned(
                  left: 32,
                  right: 32,
                  bottom: constraints.maxHeight / 2 + logoSize / 2 + 16,
                  child: const Center(
                    child: CharacterSpeechMessage(
                      speechText: '여기, 네 마음대로 그려봐!',
                      textStyle: AppTextStyles.homeQuestionBubble,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                Positioned(
                  left: 32,
                  right: 32,
                  top:
                      constraints.maxHeight / 2 +
                      logoSize / 2 +
                      (compactBrand ? 6 : 12),
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: compactBrand ? 1 : 1.2,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '단짠',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.logoLabel.copyWith(
                            fontFamily: AppTypography.brandFontFamily,
                            fontSize: nameFontSize,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '그릴수록 우리답게, 나눌수록 가깝게',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.homeCharacterLabel.copyWith(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: compactBrand ? 14 : 18,
                            letterSpacing: 0,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Positioned.fill(child: LoginDrawingPad()),
                Positioned(
                  left: 32,
                  right: 32,
                  bottom: 24,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: buttonWidth,
                        child: KakaoLoginButton(
                          onPressed: loginState.isSigningIn
                              ? null
                              : () => ref
                                    .read(
                                      socialLoginControllerProvider.notifier,
                                    )
                                    .signInWithKakao(),
                        ),
                      ),
                      if (supportsApple)
                        SizedBox(
                          width: buttonWidth,
                          child: AppleLoginButton(
                            onPressed: loginState.isSigningIn
                                ? null
                                : () => ref
                                      .read(
                                        socialLoginControllerProvider.notifier,
                                      )
                                      .signInWithApple(),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _messageFor(SocialAuthFailure failure) {
    return switch (failure.reason) {
      SocialAuthFailureReason.notConfigured => '로그인 설정이 아직 완료되지 않았습니다.',
      SocialAuthFailureReason.missingIdToken => '로그인 제공자 설정을 확인해주세요.',
      SocialAuthFailureReason.providerFailed => '로그인에 실패했습니다.',
      SocialAuthFailureReason.supabaseSessionFailed
          when failure.diagnosticCode ==
              SocialAuthFailure.appleSignupDisabled =>
        '현재 신규 가입이 제한되어 있어요. 기존에 가입한 방법으로 로그인해 주세요. (${failure.diagnosticCode})',
      SocialAuthFailureReason.supabaseSessionFailed =>
        failure.diagnosticCode == null
            ? '로그인 세션 생성에 실패했습니다.'
            : '로그인 세션 생성에 실패했습니다. (${failure.diagnosticCode})',
      SocialAuthFailureReason.unsupportedPlatform => '현재 기기에서는 지원하지 않는 로그인입니다.',
      SocialAuthFailureReason.cancelled => '',
    };
  }
}
