import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/character_speech_message.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../ai/presentation/widgets/ai_generated_content_indicator.dart';
import '../../../characters/presentation/widgets/couple_character_avatar.dart';

class QuestionAnswerPrompt extends StatelessWidget {
  const QuestionAnswerPrompt({
    super.key,
    required this.questionText,
    this.compact = false,
    this.showGeneratedIndicator = false,
    this.onGeneratedIndicatorPressed,
  });

  final String questionText;
  final bool compact;
  final bool showGeneratedIndicator;
  final VoidCallback? onGeneratedIndicatorPressed;

  @override
  Widget build(BuildContext context) {
    final layout = AppPortraitLayout.of(context);
    final desiredExtent = compact
        ? 88.0
        : MediaQuery.sizeOf(context).shortestSide >= 600
        ? 260.0
        : 180.0;
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AiGeneratedContent(
                  bodyAlignment: Alignment.topCenter,
                  showIndicator: showGeneratedIndicator,
                  onReportPressed: onGeneratedIndicatorPressed,
                  child: Semantics(
                    header: true,
                    label: showGeneratedIndicator
                        ? 'AI 생성 질문: $questionText'
                        : '질문: $questionText',
                    excludeSemantics: true,
                    child: CharacterSpeechMessage(
                      key: const Key('question-answer-prompt'),
                      speechText: questionText,
                      maxWidth: double.infinity,
                      textAlign: TextAlign.center,
                      textStyle: layout.isTablet
                          ? AppTextStyles.homeQuestionBubble.copyWith(
                              fontSize: 20,
                            )
                          : AppTextStyles.homeQuestionBubble,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CoupleCharacterAvatar(
                key: const Key('question-answer-character'),
                size: math.min(desiredExtent, constraints.maxWidth),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
