// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Match the label rendered by sign_in_with_apple on Apple platforms.
abstract final class SocialLoginButtonStyle {
  static const height = 44.0;
  static const maxTextScale = 1.3;
  static const label = TextStyle(
    inherit: false,
    fontFamily: '.SF Pro Text',
    fontSize: height * 0.43,
    letterSpacing: -0.41,
  );
}
