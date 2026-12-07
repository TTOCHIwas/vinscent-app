// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/character_speech_message.dart';
import '../../../../core/presentation/widgets/character_speech_row.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../../core/presentation/layout/app_landscape_layout.dart';
import '../../../ai/presentation/widgets/ai_generated_content_indicator.dart';
import '../../../characters/presentation/widgets/couple_character_avatar.dart';

class QuestionAnswerPromptRow extends StatelessWidget {
  const QuestionAnswerPromptRow({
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
    final characterSize = compact ? 96.0 : layout.characterExtent(96);

    return CharacterSpeechRow(
      maximumContentWidth: AppLandscapeLayout.of(context).isLandscape
          ? 600
          : 360,
      messageLeadingExtent: showGeneratedIndicator
          ? AiGeneratedContent.leadingExtent
          : 0,
      character: CoupleCharacterAvatar(
        key: Key('question-answer-character'),
        size: characterSize,
      ),
      message: AiGeneratedContent(
        bodyAlignment: Alignment.topCenter,
        showIndicator: showGeneratedIndicator,
        onReportPressed: onGeneratedIndicatorPressed,
        child: Semantics(
          label: showGeneratedIndicator
              ? 'AI 생성 질문: $questionText'
              : '질문: $questionText',
          excludeSemantics: true,
          child: CharacterSpeechMessage(
            key: const Key('question-answer-prompt'),
            speechText: questionText,
            maxWidth: double.infinity,
            maxLines: compact ? 2 : 4,
            textStyle: layout.isTablet
                ? AppTextStyles.homeQuestionBubble.copyWith(fontSize: 20)
                : AppTextStyles.homeQuestionBubble,
          ),
        ),
      ),
    );
  }
}
