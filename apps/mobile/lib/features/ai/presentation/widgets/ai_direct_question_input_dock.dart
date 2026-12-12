// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/app_answer_input.dart';
import '../../../../core/presentation/widgets/app_glass_surface.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../ai_direct_question_composer_controller.dart';
import 'ai_direct_question_submission.dart';

class AiDirectQuestionInputDock extends ConsumerWidget {
  const AiDirectQuestionInputDock({
    super.key,
    required this.controller,
    required this.availableHeight,
    required this.remainingCount,
    required this.keyboardVisible,
    required this.progress,
    required this.bottomNavigationClearance,
  });

  final AiDirectQuestionComposerController controller;
  final double availableHeight;
  final int remainingCount;
  final bool keyboardVisible;
  final double progress;
  final double bottomNavigationClearance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canAsk = remainingCount > 0;
    final bottomGap = 14 + bottomNavigationClearance - 6 * progress;
    final compact =
        availableHeight - bottomGap <
        90 + MediaQuery.textScalerOf(context).scale(84);
    return Padding(
      key: const Key('ai-direct-question-input-dock'),
      padding: EdgeInsets.fromLTRB(18, compact ? 2 : 8, 18, bottomGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!compact && progress < 1)
            ClipRect(
              child: Align(
                heightFactor: 1 - progress,
                child: Opacity(
                  opacity: 1 - progress,
                  child: const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: _PrivacyNotice(),
                  ),
                ),
              ),
            ),
          AppGlassSurface(
            key: const Key('ai-direct-input-glass'),
            cornerRadius: 28,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 5, 6, 5),
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: AppAnswerInput(
                        key: const Key('ai-direct-question-input'),
                        contentPadding: const EdgeInsets.only(
                          top: 10,
                          bottom: 14,
                        ),
                        controller: controller.questionController,
                        focusNode: controller.focusNode,
                        enabled: canAsk && !controller.isSubmitting,
                        minLines: 1,
                        maxLines: compact
                            ? 1
                            : keyboardVisible
                            ? 3
                            : 2,
                        maxLength: AiDirectQuestionComposerController
                            .maxQuestionLength,
                        hintText: canAsk ? '궁금한 걸 물어봐' : '오늘 질문은 모두 사용했어',
                      ),
                    ),
                    const SizedBox(width: 8),
                    _InlineSubmitAction(
                      enabled:
                          canAsk &&
                          !controller.isSubmitting &&
                          controller.hasValidQuestion,
                      isLoading: controller.isSubmitting,
                      onPressed: () => submitAiDirectQuestion(
                        context: context,
                        ref: ref,
                        controller: controller,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!compact)
            ListenableBuilder(
              listenable: controller.questionController,
              builder: (context, _) {
                const limit =
                    AiDirectQuestionComposerController.maxQuestionLength;
                final count = controller.characterCount;
                return AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 140),
                  alignment: Alignment.topRight,
                  child: count < limit - 30
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4, right: 12),
                            child: Text(
                              '$count / $limit',
                              key: const Key('ai-direct-character-count'),
                              style: AppTextStyles.homeCharacterLabel.copyWith(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.lock_outline_rounded,
          size: 15,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            '질문과 답변은 나만 볼 수 있어요',
            textAlign: TextAlign.center,
            style: AppTextStyles.homeCharacterLabel.copyWith(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineSubmitAction extends StatelessWidget {
  const _InlineSubmitAction({
    required this.enabled,
    required this.isLoading,
    required this.onPressed,
  });

  final bool enabled;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = enabled || isLoading
        ? AppColors.brandAction
        : AppColors.actionDisabled;
    final contentColor = enabled || isLoading
        ? AppColors.onBrandAction
        : AppColors.actionDisabledContent;

    return Semantics(
      button: true,
      enabled: enabled,
      label: isLoading ? '질문 보내는 중' : '물어보기',
      excludeSemantics: true,
      onTap: enabled && !isLoading ? onPressed : null,
      child: IconButton(
        key: const Key('ai-direct-inline-submit'),
        tooltip: '물어보기',
        onPressed: enabled && !isLoading ? onPressed : null,
        style:
            IconButton.styleFrom(
              minimumSize: const Size.square(44),
              maximumSize: const Size.square(44),
              backgroundColor: backgroundColor,
              foregroundColor: contentColor,
              disabledBackgroundColor: backgroundColor,
              disabledForegroundColor: contentColor,
              shape: const CircleBorder(),
            ).copyWith(
              overlayColor: const WidgetStatePropertyAll(
                AppColors.brandPressed,
              ),
            ),
        icon: isLoading
            ? SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  color: contentColor,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.arrow_upward_rounded, size: 24),
      ),
    );
  }
}
