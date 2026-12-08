import '../../../core/presentation/layout/app_landscape_layout.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_answer_input.dart';
import '../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../core/presentation/widgets/app_keyboard_accessory.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/presentation/widgets/word_boundary_text.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../../settings/presentation/widgets/settings_page_layout.dart';
import '../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import '../application/ai_focused_question_controller.dart';
import '../application/ai_learning_controller.dart';
import '../data/ai_focused_question_flow.dart';
import '../data/ai_focused_question_history_entry.dart';
import 'widgets/ai_focused_question_history_section.dart';
import 'widgets/ai_learning_error_message.dart';

class AiFocusedQuestionScreen extends ConsumerStatefulWidget {
  const AiFocusedQuestionScreen({super.key});

  @override
  ConsumerState<AiFocusedQuestionScreen> createState() =>
      _AiFocusedQuestionScreenState();
}

class _AiFocusedQuestionScreenState
    extends ConsumerState<AiFocusedQuestionScreen> {
  final _answerController = TextEditingController();
  final _answerFocusNode = FocusNode();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _answerController.addListener(_onAnswerChanged);
  }

  @override
  void dispose() {
    _answerController
      ..removeListener(_onAnswerChanged)
      ..dispose();
    _answerFocusNode.dispose();
    super.dispose();
  }

  void _onAnswerChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(aiFocusedQuestionControllerProvider);
    final history = ref.watch(aiFocusedQuestionHistoryProvider);
    final value = flow.asData?.value;
    final question = value?.status == AiFocusedQuestionStatus.answering
        ? value?.question
        : null;
    final normalizedAnswer = _answerController.text.trim();
    final characterCount = _answerController.text.characters.length;
    final canSubmit =
        question != null &&
        !_isSubmitting &&
        normalizedAnswer.isNotEmpty &&
        characterCount <= 500;

    final page = SettingsPageLayout(
      title: '집중 질문',
      onBackPressed: () {
        ref.invalidate(aiLearningControllerProvider);
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go('/ai');
      },
      child: flow.when(
        loading: () => const Center(child: AppLoadingIndicator(radius: 8)),
        error: (error, stackTrace) => _FocusedQuestionError(
          message: aiLearningErrorMessage(error),
          onRetry: () => ref.invalidate(aiFocusedQuestionControllerProvider),
        ),
        data: (flow) => _buildFlow(flow, history),
      ),
    );

    return ListenableBuilder(
      listenable: _answerFocusNode,
      child: page,
      builder: (context, child) => AppKeyboardAccessoryLayout(
        isActive: question != null && _answerFocusNode.hasFocus,
        accessory: AppTextInputKeyboardAccessory(
          characterCountKey: const Key('ai-focused-character-count'),
          characterCount: characterCount,
          maxLength: 500,
          actionKey: const Key('ai-focused-submit'),
          actionLabel: '다음',
          loadingLabel: '처리 중',
          enabled: canSubmit,
          isLoading: _isSubmitting,
          horizontalPadding: 20,
          onPressed: () {
            if (question == null) {
              return;
            }
            _submitAnswer(
              questionId: question.id,
              answerText: normalizedAnswer,
            );
          },
        ),
        child: child!,
      ),
    );
  }

  Widget _buildFlow(
    AiFocusedQuestionFlow flow,
    AsyncValue<List<AiFocusedQuestionHistoryEntry>> history,
  ) {
    return switch (flow.status) {
      AiFocusedQuestionStatus.answering => _buildQuestion(flow, history),
      AiFocusedQuestionStatus.waitingPartner => _FocusedQuestionStatusView(
        icon: Icons.hourglass_top_rounded,
        title: '내 질문은 모두 답했어',
        message: '상대방이 남은 질문에 답하면 함께 완료돼',
        progress: flow.progress,
        history: history,
      ),
      AiFocusedQuestionStatus.completed => _FocusedQuestionStatusView(
        icon: Icons.check_circle_outline_rounded,
        title: '24개의 질문을 모두 완료했어',
        message: '둘의 답변을 정리하고 있어',
        progress: flow.progress,
        history: history,
      ),
    };
  }

  final _answerAreaKey = GlobalKey();

  Widget _buildQuestion(
    AiFocusedQuestionFlow flow,
    AsyncValue<List<AiFocusedQuestionHistoryEntry>> history,
  ) {
    final question = flow.question!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final tablet = AppPortraitLayout.of(context).isTablet;
        final landscape = AppLandscapeLayout.of(context).isLandscape;
        final expands = tablet || landscape;
        final answer = KeyedSubtree(
          key: _answerAreaKey,
          child: SizedBox(
            height: expands
                ? (constraints.maxHeight * (landscape ? .4 : .32)).clamp(
                    180.0,
                    360.0,
                  )
                : null,
            child: AppAnswerInput(
              key: const Key('ai-focused-answer-input'),
              controller: _answerController,
              focusNode: _answerFocusNode,
              enabled: !_isSubmitting,
              expands: expands,
              minLines: expands ? null : 5,
              maxLines: expands ? null : 8,
              maxLength: 500,
              presentation: landscape
                  ? AppAnswerInputPresentation.document
                  : AppAnswerInputPresentation.writing,
            ),
          ),
        );
        final questionContent = <Widget>[
          _FocusedQuestionProgressView(progress: flow.progress),
          SizedBox(height: landscape ? 24 : 44),
          WordBoundaryText(
            question.text,
            key: const Key('ai-focused-question-text'),
            style: AppTypography.withFontSize(
              AppTextStyles.homeQuestionBubble,
              24,
            ),
          ),
          if (question.partnerAnswered)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                '상대방은 이미 답했어. 네 답을 남기면 함께 완료돼',
                style: AppTextStyles.homeBody.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          SizedBox(height: landscape ? 24 : 32),
          answer,
        ];
        return AppLandscapePanes(
          primaryFraction: .55,
          minimumPrimaryWidth: 300,
          minimumSecondaryWidth: 260,
          primary: SingleChildScrollView(
            key: const PageStorageKey('ai-focused-question-scroll'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: questionContent,
            ),
          ),
          secondary: _FocusedQuestionHistoryPane(history: history),
          fallback: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
              bottom: 32 + ShellFloatingDockScope.bottomOf(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...questionContent,
                _FocusedQuestionHistory(history: history),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submitAnswer({
    required String questionId,
    required String answerText,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isSubmitting = true;
    });

    try {
      await ref
          .read(aiFocusedQuestionControllerProvider.notifier)
          .submitAnswer(questionId: questionId, answerText: answerText);
      _answerController.clear();
      ref.invalidate(aiLearningControllerProvider);
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(aiLearningErrorMessage(error))));
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }
}

class _FocusedQuestionProgressView extends StatelessWidget {
  const _FocusedQuestionProgressView({required this.progress});

  final AiFocusedQuestionProgress progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: WordBoundaryText(
                '내 답변 ${progress.myAnsweredCount} / ${progress.totalCount}',
                key: const Key('ai-focused-my-progress'),
                style: AppTextStyles.homeBodyMedium,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: WordBoundaryText(
                '함께 완료 ${progress.coupleCompletedCount} / ${progress.totalCount}',
                key: const Key('ai-focused-couple-progress'),
                textAlign: TextAlign.right,
                style: AppTextStyles.homeBody.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            minHeight: 6,
            value: progress.myCompletionRatio,
            color: AppColors.selection,
            backgroundColor: AppColors.settingsIconBackground,
          ),
        ),
      ],
    );
  }
}

class _FocusedQuestionStatusView extends StatelessWidget {
  const _FocusedQuestionStatusView({
    required this.icon,
    required this.title,
    required this.message,
    required this.progress,
    required this.history,
  });

  final IconData icon;
  final String title;
  final String message;
  final AiFocusedQuestionProgress progress;
  final AsyncValue<List<AiFocusedQuestionHistoryEntry>> history;

  @override
  Widget build(BuildContext context) {
    final statusContent = <Widget>[
      _FocusedQuestionProgressView(progress: progress),
      const SizedBox(height: 72),
      Icon(icon, size: 36, color: AppColors.textPrimary),
      const SizedBox(height: 16),
      WordBoundaryText(
        title,
        textAlign: TextAlign.center,
        style: AppTextStyles.homeBodyMedium,
      ),
      const SizedBox(height: 8),
      WordBoundaryText(
        message,
        textAlign: TextAlign.center,
        style: AppTextStyles.homeBody.copyWith(color: AppColors.textMuted),
      ),
    ];
    return AppLandscapePanes(
      primaryFraction: .55,
      minimumPrimaryWidth: 300,
      minimumSecondaryWidth: 260,
      primary: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: statusContent,
      ),
      secondary: _FocusedQuestionHistoryPane(history: history),
      fallback: ListView(
        padding: EdgeInsets.only(
          bottom: 32 + ShellFloatingDockScope.bottomOf(context),
        ),
        children: [
          ...statusContent,
          _FocusedQuestionHistory(history: history),
        ],
      ),
    );
  }
}

class _FocusedQuestionHistoryPane extends StatelessWidget {
  const _FocusedQuestionHistoryPane({required this.history});

  final AsyncValue<List<AiFocusedQuestionHistoryEntry>> history;

  @override
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('ai-focused-history-scroll'),
    padding: EdgeInsets.only(
      bottom: 32 + ShellFloatingDockScope.bottomOf(context),
    ),
    children: [_FocusedQuestionHistory(history: history, standalone: true)],
  );
}

class _FocusedQuestionHistory extends ConsumerWidget {
  const _FocusedQuestionHistory({
    required this.history,
    this.standalone = false,
  });

  final AsyncValue<List<AiFocusedQuestionHistoryEntry>> history;
  final bool standalone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = history.when(
      loading: () => Padding(
        key: const Key('ai-focused-history-loading'),
        padding: EdgeInsets.only(top: standalone ? 16 : 40),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: AppLoadingIndicator(radius: 8),
          ),
        ),
      ),
      error: (error, stackTrace) => standalone
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WordBoundaryText(
                  '기록을 불러오지 못했어',
                  style: AppTextStyles.homeBody,
                ),
                IconButton(
                  tooltip: '기록 다시 불러오기',
                  onPressed: () =>
                      ref.invalidate(aiFocusedQuestionHistoryProvider),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            )
          : const SizedBox.shrink(),
      data: (entries) {
        if (entries.isEmpty) {
          return standalone
              ? const WordBoundaryText(
                  '함께 답을 마치면 여기에 쌓여',
                  style: AppTextStyles.homeBody,
                )
              : const SizedBox.shrink();
        }

        return Padding(
          padding: EdgeInsets.only(top: standalone ? 0 : 48),
          child: AiFocusedQuestionHistorySection(
            entries: entries,
            showHeading: !standalone,
          ),
        );
      },
    );
    if (!standalone) return content;
    return Column(
      key: const Key('ai-focused-history-pane'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WordBoundaryText('함께 답한 기록', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 16),
        content,
      ],
    );
  }
}

class _FocusedQuestionError extends StatelessWidget {
  const _FocusedQuestionError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WordBoundaryText(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.homeBody,
          ),
          const SizedBox(height: 16),
          IconButton(
            onPressed: onRetry,
            tooltip: '다시 시도',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }
}
