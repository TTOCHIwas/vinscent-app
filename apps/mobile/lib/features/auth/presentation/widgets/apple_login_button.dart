// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'social_login_button_style.dart';

class AppleLoginButton extends StatelessWidget {
  const AppleLoginButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: SocialLoginButtonStyle.maxTextScale,
        child: SignInWithAppleButton(
          onPressed: onPressed,
          text: 'Apple로 로그인',
          height: SocialLoginButtonStyle.height,
          style: SignInWithAppleButtonStyle.black,
          borderRadius: BorderRadius.circular(12),
          iconAlignment: SignInWithAppleIconAlignment.center,
        ),
      ),
    );
  }
}
