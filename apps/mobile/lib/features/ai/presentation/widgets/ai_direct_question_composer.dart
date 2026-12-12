// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/date/today_controller.dart';
import '../../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import '../../../../core/presentation/widgets/app_keyboard_accessory.dart';
import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../../core/presentation/widgets/word_boundary_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/ai_direct_question_controller.dart';
import '../../data/ai_direct_question_history.dart';
import '../../data/ai_direct_question_repository.dart';
import '../ai_direct_question_composer_controller.dart';
import '../../../characters/presentation/widgets/couple_character_avatar.dart';
import 'ai_direct_question_entry_view.dart';
import 'ai_direct_question_input_dock.dart';
import 'ai_learning_error_message.dart';

class AiDirectQuestionComposer extends ConsumerStatefulWidget {
  const AiDirectQuestionComposer({super.key, required this.controller});

  final AiDirectQuestionComposerController controller;

  @override
  ConsumerState<AiDirectQuestionComposer> createState() =>
      _AiDirectQuestionComposerState();
}

class _AiDirectQuestionComposerState
    extends ConsumerState<AiDirectQuestionComposer> {
  GoRouterDelegate? _router;
  String? _answerId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context)?.routerDelegate;
    if (router == _router) return;
    _router?.removeListener(_onRouteChanged);
    _router = router?..addListener(_onRouteChanged);
  }

  void _onRouteChanged() {
    final path = _router?.currentConfiguration.uri.path;
    if (path == '/home' || path == '/calendar') _clearAnswer();
  }

  void _clearAnswer() {
    if (_answerId != null) setState(() => _answerId = null);
  }

  @override
  void dispose() {
    _router?.removeListener(_onRouteChanged);
    super.dispose();
  }

  AiDirectQuestionEntry? _visibleQuestion(AiDirectQuestionHistory history) {
    final questions = history.questions;
    return questions.where((entry) => entry.isPending).firstOrNull ??
        questions
            .where((entry) => entry.id == _answerId && entry.followUp == null)
            .firstOrNull ??
        questions
            .where(
              (entry) =>
                  entry.followUp?.status ==
                  AiDirectQuestionFollowUpStatus.pending,
            )
            .firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(todayControllerProvider, (_, _) async {
      _clearAnswer();
      try {
        await ref.read(aiDirectQuestionControllerProvider.notifier).refresh();
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(aiLearningErrorMessage(error))));
      }
    });
    ref.listen(aiDirectQuestionControllerProvider, (previous, next) {
      final before = previous?.value;
      final after = next.asData?.value;
      if (before == null || after == null) return;
      final latest = after.questions.firstOrNull;
      if (latest != null &&
          widget.controller.isSubmitting &&
          !before.questions.any((entry) => entry.id == latest.id)) {
        _answerId = latest.id;
      } else {
        final pending = before.questions
            .where((entry) => entry.isPending)
            .firstOrNull;
        if (pending != null) _answerId = pending.id;
      }
    });
    final history = ref.watch(aiDirectQuestionControllerProvider);

    return history.when(
      loading: () => const SizedBox(
        height: 180,
        child: Center(child: AppLoadingIndicator(radius: 8)),
      ),
      error: (error, stackTrace) => _ComposerError(
        message: aiLearningErrorMessage(error),
        onRetry: () => ref.invalidate(aiDirectQuestionControllerProvider),
      ),
      data: (value) => _DirectQuestionComposerContent(
        history: value,
        latestQuestion: _visibleQuestion(value),
        controller: widget.controller,
        onRefresh: () =>
            ref.read(aiDirectQuestionControllerProvider.notifier).refresh(),
        onApproveFollowUp: (questionId) => _decideFollowUp(
          context,
          ref,
          questionId,
          AiDirectQuestionFollowUpDecision.approve,
        ),
        onDismissFollowUp: (questionId) => _decideFollowUp(
          context,
          ref,
          questionId,
          AiDirectQuestionFollowUpDecision.dismiss,
        ),
      ),
    );
  }

  Future<void> _decideFollowUp(
    BuildContext context,
    WidgetRef ref,
    String questionId,
    AiDirectQuestionFollowUpDecision decision,
  ) async {
    try {
      await ref
          .read(aiDirectQuestionControllerProvider.notifier)
          .decideFollowUp(questionId, decision);
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(aiLearningErrorMessage(error))));
    }
  }
}

class _DirectQuestionComposerContent extends StatelessWidget {
  const _DirectQuestionComposerContent({
    required this.latestQuestion,
    required this.history,
    required this.controller,
    required this.onRefresh,
    required this.onApproveFollowUp,
    required this.onDismissFollowUp,
  });

  final AiDirectQuestionHistory history;
  final AiDirectQuestionEntry? latestQuestion;
  final AiDirectQuestionComposerController controller;
  final RefreshCallback onRefresh;
  final Future<void> Function(String questionId) onApproveFollowUp;
  final Future<void> Function(String questionId) onDismissFollowUp;

  @override
  Widget build(BuildContext context) {
    final latestQuestion = this.latestQuestion;
    final keyboardVisible = AppKeyboardVisibility.of(context);
    final inset = AppKeyboardVisibility.insetOf(context);
    final progress = !keyboardVisible
        ? 0.0
        : inset == 0 || MediaQuery.disableAnimationsOf(context)
        ? 1.0
        : Curves.easeInOut.transform((inset / 180).clamp(0.0, 1.0));
    return Padding(
      padding: EdgeInsets.only(
        right: ShellFloatingDockScope.trailingOf(context),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: TextFieldTapRegion(
            child: LayoutBuilder(
              builder: (context, area) => Column(
                key: const Key('ai-direct-question-composer'),
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.textMuted,
                      onRefresh: onRefresh,
                      child: LayoutBuilder(
                        builder: (context, constraints) => ListView(
                          key: const Key('ai-direct-question-conversation'),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.manual,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          children: [
                            GestureDetector(
                              key: const Key('ai-direct-question-content'),
                              behavior: HitTestBehavior.translucent,
                              onTap: controller.focusNode.unfocus,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Padding(
                                  padding: _contentPadding,
                                  child: latestQuestion == null
                                      ? Center(
                                          child: _DirectQuestionGuide(
                                            availableHeight:
                                                constraints.maxHeight,
                                            progress: progress,
                                            canAsk: history.remainingCount > 0,
                                            onSuggestionPressed:
                                                controller.useStarterQuestion,
                                          ),
                                        )
                                      : AiDirectQuestionExchange(
                                          entry: latestQuestion,
                                          questionBubbleKey: const Key(
                                            'ai-direct-latest-question-bubble',
                                          ),
                                          isLatest: true,
                                          onApproveFollowUp: onApproveFollowUp,
                                          onDismissFollowUp: onDismissFollowUp,
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (latestQuestion == null &&
                      history.remainingCount > 0 &&
                      progress > 0 &&
                      area.maxHeight >=
                          124 + MediaQuery.textScalerOf(context).scale(24))
                    _QuestionTransition(
                      fraction: progress,
                      child: _StarterQuestionChips(
                        onPressed: controller.useStarterQuestion,
                      ),
                    ),
                  AiDirectQuestionInputDock(
                    progress: progress,
                    availableHeight: area.maxHeight,
                    controller: controller,
                    remainingCount: history.remainingCount,
                    keyboardVisible: keyboardVisible,
                    bottomNavigationClearance:
                        ShellFloatingDockScope.horizontalOf(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _contentPadding = EdgeInsets.fromLTRB(22, 16, 22, 20);

class _DirectQuestionGuide extends StatelessWidget {
  const _DirectQuestionGuide({
    required this.availableHeight,
    required this.progress,
    required this.canAsk,
    required this.onSuggestionPressed,
  });

  final double availableHeight;
  final double progress;
  final bool canAsk;
  final ValueChanged<String> onSuggestionPressed;

  static const _starters = [
    (id: 'partner-rest', text: '지친 날엔 어떻게 해주면 좋을까?'),
    (id: 'weekend', text: '우리에게 잘 맞는 데이트는?'),
    (id: 'similarities', text: '우린 어떤 점이 비슷할까?'),
  ];

  @override
  Widget build(BuildContext context) {
    final layout = AppPortraitLayout.of(context);
    final extent = layout.characterExtent(192);
    final large = (availableHeight * .4).clamp(108.0, extent);
    final prompt = canAsk ? '우리에 대해 궁금한 게 있어?' : '오늘은 여기까지 물어봤어';
    final style = AppTextStyles.homeQuestionBubble.copyWith(
      fontSize: 21,
      fontWeight: FontWeight.w700,
    );
    const gap = 12.0;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: LayoutBuilder(
        builder: (context, constraints) {
          var size = large;
          if (progress > 0) {
            final direction = Directionality.of(context);
            final scaler = MediaQuery.textScalerOf(context);
            final locale = Localizations.maybeLocaleOf(context);
            final resolved = DefaultTextStyle.of(context).style.merge(style);
            final text = keepWordsTogether(
              prompt,
              maxTextWidth: constraints.maxWidth,
              style: resolved,
              textDirection: direction,
              textScaler: scaler,
              locale: locale,
            );
            final painter = TextPainter(
              text: TextSpan(text: text, style: resolved),
              textDirection: direction,
              textScaler: scaler,
              locale: locale,
            )..layout(maxWidth: constraints.maxWidth);
            final room =
                availableHeight -
                _contentPadding.vertical -
                painter.height -
                gap;
            painter.dispose();
            final target = room.clamp(56.0, layout.characterExtent(160));
            size = large + (target - large) * progress;
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: size,
                key: const Key('ai-direct-guide-character'),
                child: FittedBox(child: CoupleCharacterAvatar(size: extent)),
              ),
              const SizedBox(height: gap),
              WordBoundaryText(
                prompt,
                key: const Key('ai-direct-guide-prompt'),
                textAlign: TextAlign.center,
                style: style,
              ),
              if (canAsk && progress < 1)
                _QuestionTransition(
                  fraction: 1 - progress,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 4),
                      WordBoundaryText(
                        '내가 기억하는 걸 알려줄게',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.homeBody.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 22),
                      for (final option in _starters) ...[
                        if (option != _starters.first)
                          const Divider(
                            height: 1,
                            thickness: .5,
                            color: AppColors.settingsDivider,
                          ),
                        _StarterQuestionOption(
                          optionKey: Key('ai-direct-suggestion-${option.id}'),
                          question: option.text,
                          onPressed: onSuggestionPressed,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _QuestionTransition extends StatelessWidget {
  const _QuestionTransition({required this.fraction, required this.child});
  final double fraction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: fraction < .5,
      child: ClipRect(
        child: Align(
          heightFactor: fraction,
          child: Opacity(opacity: fraction, child: child),
        ),
      ),
    );
  }
}

class _StarterQuestionChips extends StatelessWidget {
  const _StarterQuestionChips({required this.onPressed});
  final ValueChanged<String> onPressed;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const Key('ai-direct-suggestion-strip'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          for (final option in _DirectQuestionGuide._starters) ...[
            if (option != _DirectQuestionGuide._starters.first)
              const SizedBox(width: 8),
            Material(
              color: AppColors.settingsBackground,
              shape: const StadiumBorder(),
              child: InkWell(
                key: Key('ai-direct-chip-${option.id}'),
                customBorder: const StadiumBorder(),
                onTap: () => onPressed(option.text),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Center(
                      child: Text(
                        option.text,
                        style: AppTextStyles.homeBodyMedium.copyWith(
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StarterQuestionOption extends StatelessWidget {
  const _StarterQuestionOption({
    required this.optionKey,
    required this.question,
    required this.onPressed,
  });

  final Key optionKey;
  final String question;
  final ValueChanged<String> onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: optionKey,
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onPressed(question),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: WordBoundaryText(
                  question,
                  style: AppTextStyles.homeBodyMedium,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.north_east_rounded,
                size: 20,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComposerError extends StatelessWidget {
  const _ComposerError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        children: [
          Expanded(
            child: WordBoundaryText(message, style: AppTextStyles.homeBody),
          ),
          IconButton(
            tooltip: '다시 시도',
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }
}
