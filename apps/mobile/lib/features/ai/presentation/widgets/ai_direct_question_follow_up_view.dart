// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_action_button.dart';
import '../../../../core/presentation/widgets/word_boundary_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../data/ai_direct_question_history.dart';

class AiDirectQuestionFollowUpView extends StatefulWidget {
  const AiDirectQuestionFollowUpView({
    super.key,
    required this.questionId,
    required this.followUp,
    required this.onApprove,
    required this.onDismiss,
  });

  final String questionId;
  final AiDirectQuestionFollowUp followUp;
  final Future<void> Function() onApprove;
  final Future<void> Function() onDismiss;

  @override
  State<AiDirectQuestionFollowUpView> createState() =>
      _AiDirectQuestionFollowUpViewState();
}

class _AiDirectQuestionFollowUpViewState
    extends State<AiDirectQuestionFollowUpView> {
  _FollowUpAction? _activeAction;

  @override
  Widget build(BuildContext context) {
    final followUp = widget.followUp;
    final isPending = followUp.status == AiDirectQuestionFollowUpStatus.pending;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.settingsBackground,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WordBoundaryText(
                  isPending ? '둘이 함께 알아볼까?' : '둘이 답할 질문으로 남겨뒀어',
                  style: AppTextStyles.homeCharacterLabel.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                WordBoundaryText(
                  followUp.questionText,
                  key: Key('ai-direct-follow-up-question-${widget.questionId}'),
                  style: AppTextStyles.homeBodyMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (isPending) ...[
                  const SizedBox(height: 8),
                  WordBoundaryText(
                    '이 질문만 상대와 공유돼요',
                    style: AppTextStyles.homeCharacterLabel.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppActionButton(
                    key: Key(
                      'ai-direct-follow-up-approve-${widget.questionId}',
                    ),
                    label: '둘이 답할 질문으로 남기기',
                    enabled: _activeAction == null,
                    isLoading: _activeAction == _FollowUpAction.approve,
                    onPressed: () =>
                        _submit(_FollowUpAction.approve, widget.onApprove),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (isPending) ...[
          const SizedBox(height: 4),
          TextButton(
            key: Key('ai-direct-follow-up-dismiss-${widget.questionId}'),
            onPressed: _activeAction == null
                ? () => _submit(_FollowUpAction.dismiss, widget.onDismiss)
                : null,
            style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
            child: _activeAction == _FollowUpAction.dismiss
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('건너뛰기'),
          ),
        ],
      ],
    );
  }

  Future<void> _submit(
    _FollowUpAction action,
    Future<void> Function() submit,
  ) async {
    if (_activeAction != null) {
      return;
    }
    setState(() {
      _activeAction = action;
    });
    try {
      await submit();
    } finally {
      if (mounted) {
        setState(() {
          _activeAction = null;
        });
      }
    }
  }
}

enum _FollowUpAction { approve, dismiss }
