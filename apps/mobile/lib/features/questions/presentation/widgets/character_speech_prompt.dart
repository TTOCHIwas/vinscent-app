import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/character_speech_message.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../characters/presentation/widgets/couple_character_avatar.dart';

class CharacterSpeechPrompt extends StatelessWidget {
  const CharacterSpeechPrompt({
    super.key,
    this.labelText,
    required this.speechText,
    this.characterLabel = '캐릭터',
    this.maxSpeechWidth = 300,
    this.characterSize = 140,
    this.speechTextStyle = AppTextStyles.homeCharacterLabel,
    this.speechTextAlign = TextAlign.start,
    this.onSpeechTap,
    this.onCharacterTap,
  });

  final String? labelText;
  final String speechText;
  final String characterLabel;
  final double maxSpeechWidth;
  final double characterSize;
  final TextStyle speechTextStyle;
  final TextAlign speechTextAlign;
  final VoidCallback? onSpeechTap;
  final VoidCallback? onCharacterTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (labelText case final label?) ...[
          Text(label, style: AppTextStyles.homeBodyMedium),
          const SizedBox(height: 20),
        ],
        _OptionalTap(
          onTap: onSpeechTap,
          borderRadius: BorderRadius.circular(4),
          child: CharacterSpeechMessage(
            speechText: speechText,
            maxWidth: maxSpeechWidth,
            textStyle: speechTextStyle,
            textAlign: speechTextAlign,
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) => CoupleCharacterAvatar(
            label: characterLabel,
            onTap: onCharacterTap,
            size: math.min(characterSize, constraints.maxWidth),
          ),
        ),
      ],
    );
  }
}

class _OptionalTap extends StatelessWidget {
  const _OptionalTap({
    required this.child,
    required this.borderRadius,
    this.onTap,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return child;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: borderRadius, child: child),
    );
  }
}
