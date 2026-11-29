import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/assets/app_icons.dart';
import '../../../core/presentation/widgets/character_speech_message.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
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
          builder: (context, constraints) => Padding(
            padding: const EdgeInsets.fromLTRB(32, 24, 32, 24),
            child: Column(
              children: [
                if (constraints.maxHeight >= 480) ...[
                  SizedBox.square(
                    dimension: 48,
                    child: SvgPicture.asset(
                      AppIcons.appIcon,
                      fit: BoxFit.contain,
                      semanticsLabel: '단짠 앱 아이콘',
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                const CharacterSpeechMessage(
                  speechText: '여기, 네 마음대로 그려봐!',
                  textStyle: AppTextStyles.homeQuestionBubble,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Expanded(child: LoginDrawingPad()),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: Column(
                    spacing: 8,
                    children: [
                      KakaoLoginButton(
                        onPressed: loginState.isSigningIn
                            ? null
                            : () => ref
                                  .read(socialLoginControllerProvider.notifier)
                                  .signInWithKakao(),
                      ),
                      if (AppleSignInAvailability.isSupported)
                        AppleLoginButton(
                          onPressed: loginState.isSigningIn
                              ? null
                              : () => ref
                                    .read(
                                      socialLoginControllerProvider.notifier,
                                    )
                                    .signInWithApple(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _messageFor(SocialAuthFailure failure) {
    return switch (failure.reason) {
      SocialAuthFailureReason.notConfigured => '로그인 설정이 아직 완료되지 않았습니다.',
      SocialAuthFailureReason.missingIdToken => '로그인 제공자 설정을 확인해주세요.',
      SocialAuthFailureReason.providerFailed => '로그인에 실패했습니다.',
      SocialAuthFailureReason.supabaseSessionFailed => '로그인 세션 생성에 실패했습니다.',
      SocialAuthFailureReason.unsupportedPlatform => '현재 기기에서는 지원하지 않는 로그인입니다.',
      SocialAuthFailureReason.cancelled => '',
    };
  }
}
