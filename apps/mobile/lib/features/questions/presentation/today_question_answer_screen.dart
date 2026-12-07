import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/presentation/layout/app_landscape_layout.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import '../../../core/presentation/widgets/app_action_button.dart';
import '../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../core/presentation/widgets/app_action_tone.dart';
import '../../../core/presentation/widgets/app_answer_input.dart';
import '../../../core/presentation/widgets/app_horizontal_swipe_region.dart';
import '../../../core/presentation/widgets/app_keyboard_accessory.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../ai/presentation/widgets/ai_question_feedback_section.dart';
import '../../safety/data/safety_report.dart';
import '../../safety/presentation/safety_report_sheet.dart';
import '../../story_loops/application/story_loop_detail_navigation_provider.dart';
import '../application/question_answer_submit_controller.dart';
import '../application/daily_question_detail_provider.dart';
import '../application/question_detail_provider.dart';
import '../data/daily_question.dart';
import '../data/daily_question_answer_state.dart';
import '../data/question_detail_state.dart';
import 'question_route_context.dart';
import 'widgets/question_answer_prompt.dart';
import 'widgets/question_answer_sections.dart';
import 'widgets/question_detail_header.dart';

class TodayQuestionAnswerScreen extends ConsumerWidget {
  const TodayQuestionAnswerScreen({
    super.key,
    this.targetDate,
    this.hasInvalidTargetDate = false,
    this.backLocation = '/home',
  });

  final DateTime? targetDate;
  final bool hasInvalidTargetDate;
  final String backLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (hasInvalidTargetDate) {
      return _QuestionPageFrame(
        onBackPressed: () => _goBack(context, backLocation),
        child: const _QuestionUnavailableMessage(
          reason: QuestionDetailUnavailableReason.invalidDate,
        ),
      );
    }

    final navigation = ref
        .watch(storyLoopDetailNavigationProvider(targetDate))
        .when(
          loading: () => null,
          error: (error, stackTrace) => null,
          data: (state) => state,
        );
    final questionDetail = ref.watch(questionDetailProvider(targetDate));

    final routeContext = QuestionRouteContext.fromQuestionScreen(
      backLocation: backLocation,
      targetDate: targetDate,
    );

    final page = questionDetail.when(
      loading: () => _QuestionPageFrame(
        onBackPressed: () => _goBack(context, backLocation),
        child: const _CenteredLoader(),
      ),
      error: (error, stackTrace) => _QuestionPageFrame(
        onBackPressed: () => _goBack(context, backLocation),
        child: _QuestionLoadError(onRetry: () => _retry(ref)),
      ),
      data: (questionState) {
        return switch (questionState) {
          LoadedQuestionDetailState() => _QuestionPageFrame(
            question: questionState.question,
            onBackPressed: () => _goBack(context, backLocation),
            child: _QuestionDetailContent(
              question: questionState.question,
              child: Column(
                children: [
                  QuestionAnswerOverview(
                    answerState: questionState.answerState,
                    myEmptyMessage: questionState.canEdit
                        ? '이곳을 눌러서 답변을 입력해주세요'
                        : '이 날에는 답변하지 않았어요',
                    partnerHiddenMessage: questionState.canEdit
                        ? PartnerQuestionAnswerSection.todayHiddenMessage
                        : PartnerQuestionAnswerSection.historyHiddenMessage,
                    onMyAnswerPressed: questionState.canEdit
                        ? () => context.push(routeContext.buildEditLocation())
                        : null,
                  ),
                  if (questionState.answerState?.hasBothAnswers ?? false)
                    AiQuestionFeedbackSection(
                      dailyQuestionId: questionState.question.dailyQuestionId,
                      presentation:
                          AiQuestionFeedbackPresentation.characterSpeech,
                    ),
                ],
              ),
            ),
          ),
          UnavailableQuestionDetailState() => _QuestionPageFrame(
            onBackPressed: () => _goBack(context, backLocation),
            child: _QuestionUnavailableMessage(reason: questionState.reason),
          ),
        };
      },
    );

    final previousDate = navigation?.previousDate;
    final nextDate = navigation?.nextDate;
    return AppHorizontalSwipeRegion(
      key: const Key('question-date-swipe-region'),
      onSwipeRight: previousDate == null
          ? null
          : () => context.go(_questionDetailLocation(previousDate)),
      onSwipeLeft: nextDate == null
          ? null
          : () => context.go(_questionDetailLocation(nextDate)),
      child: page,
    );
  }

  void _retry(WidgetRef ref) {
    final retryTargetDate = targetDate;
    ref.invalidate(dailyQuestionDetailProvider);
    ref.invalidate(questionDetailProvider(retryTargetDate));
  }

  String _questionDetailLocation(DateTime date) {
    return QuestionRouteContext.fromQuestionScreen(
      backLocation: backLocation,
      targetDate: date,
    ).buildQuestionLocation();
  }
}

void _goBack(BuildContext context, String fallbackLocation) {
  if (context.canPop()) {
    context.pop();
    return;
  }

  context.go(fallbackLocation);
}

class _QuestionUnavailableMessage extends StatelessWidget {
  const _QuestionUnavailableMessage({required this.reason});

  final QuestionDetailUnavailableReason reason;

  @override
  Widget build(BuildContext context) {
    return _StateMessage(title: _title, message: _message);
  }

  String get _title {
    return switch (reason) {
      QuestionDetailUnavailableReason.invalidDate => '날짜를 확인할 수 없어요',
      QuestionDetailUnavailableReason.unavailable => '질문을 확인할 수 없어요',
      QuestionDetailUnavailableReason.beforeRelationshipStartDate =>
        '아직 기록이 없어요',
      QuestionDetailUnavailableReason.futureDate => '아직 열리지 않은 질문이에요',
      QuestionDetailUnavailableReason.noQuestion => '이 날의 질문이 없어요',
    };
  }

  String get _message {
    return switch (reason) {
      QuestionDetailUnavailableReason.invalidDate => '달력에서 다시 날짜를 선택해주세요.',
      QuestionDetailUnavailableReason.unavailable =>
        '커플 연결과 첫 만남 날짜를 먼저 완료해주세요.',
      QuestionDetailUnavailableReason.beforeRelationshipStartDate =>
        '연애 시작일 이후의 질문만 확인할 수 있어요.',
      QuestionDetailUnavailableReason.futureDate =>
        '오늘 이후의 질문은 해당 날짜가 되면 확인할 수 있어요.',
      QuestionDetailUnavailableReason.noQuestion => '질문이 생성된 날짜를 달력에서 선택해주세요.',
    };
  }
}

class _QuestionEditUnavailableMessage extends StatelessWidget {
  const _QuestionEditUnavailableMessage();

  @override
  Widget build(BuildContext context) {
    return const _StateMessage(
      title: '답변을 작성할 수 없어요',
      message: '이 질문은 더 이상 답변을 작성할 수 없어요.',
    );
  }
}

class TodayQuestionAnswerEditScreen extends ConsumerWidget {
  const TodayQuestionAnswerEditScreen({
    super.key,
    this.routeContext = const QuestionRouteContext(
      source: QuestionRouteSource.home,
    ),
  });

  final QuestionRouteContext routeContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questionDetail = ref.watch(
      questionDetailProvider(routeContext.targetDate),
    );

    final canPopToQuestion =
        routeContext.source == QuestionRouteSource.home && context.canPop();

    return PopScope(
      canPop: canPopToQuestion,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _goBackToQuestion(context, routeContext);
        }
      },
      child: questionDetail.when(
        loading: () => _QuestionPageFrame(
          onBackPressed: () => _goBackToQuestion(context, routeContext),
          child: const _CenteredLoader(),
        ),
        error: (error, stackTrace) => _QuestionPageFrame(
          onBackPressed: () => _goBackToQuestion(context, routeContext),
          child: _QuestionLoadError(
            onRetry: () =>
                ref.invalidate(questionDetailProvider(routeContext.targetDate)),
          ),
        ),
        data: (questionState) {
          return switch (questionState) {
            LoadedQuestionDetailState() when questionState.canEdit =>
              _AnswerForm(
                key: ValueKey(
                  questionState.answerState?.myAnswerId ?? 'empty-answer',
                ),
                question: questionState.question,
                answerState: questionState.answerState,
                routeContext: routeContext,
              ),
            LoadedQuestionDetailState() => _QuestionPageFrame(
              question: questionState.question,
              onBackPressed: () => _goBackToQuestion(context, routeContext),
              child: const _QuestionEditUnavailableMessage(),
            ),
            UnavailableQuestionDetailState() => _QuestionPageFrame(
              onBackPressed: () => _goBackToQuestion(context, routeContext),
              child: _QuestionUnavailableMessage(reason: questionState.reason),
            ),
          };
        },
      ),
    );
  }
}

void _goBackToQuestion(
  BuildContext context,
  QuestionRouteContext routeContext,
) {
  if (routeContext.source == QuestionRouteSource.home && context.canPop()) {
    context.pop();
    return;
  }

  context.go(routeContext.buildQuestionLocation());
}

class _QuestionLoadError extends StatelessWidget {
  const _QuestionLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _StateMessage(
          title: '질문을 불러오지 못했어요',
          message: '잠시 후 다시 시도해 주세요.',
        ),
        const SizedBox(height: 16),
        AppActionButton(label: '다시 시도', enabled: true, onPressed: onRetry),
      ],
    );
  }
}

class _QuestionPageFrame extends StatelessWidget {
  const _QuestionPageFrame({
    required this.onBackPressed,
    required this.child,
    this.question,
  });

  final DailyQuestion? question;
  final VoidCallback onBackPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        QuestionDetailHeader(
          assignedDate: question?.assignedDate,
          onBackPressed: onBackPressed,
        ),
        Expanded(child: AppPortraitContent(child: child)),
      ],
    );
  }
}

class _QuestionDetailContent extends StatelessWidget {
  const _QuestionDetailContent({required this.question, required this.child});

  final DailyQuestion question;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomNavigationClearance = math.max(
      MediaQuery.paddingOf(context).bottom,
      ShellFloatingDockScope.bottomOf(context),
    );

    final prompt = QuestionAnswerPrompt(
      questionText: question.questionText,
      showGeneratedIndicator: _isAiGeneratedQuestion(question),
      onGeneratedIndicatorPressed: _buildAiQuestionReportAction(
        context,
        question,
      ),
    );
    return AppLandscapePanes(
      primary: _QuestionSceneViewport(child: prompt),
      secondary: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: ShellFloatingDockScope.bottomOf(context),
        ),
        child: child,
      ),
      fallback: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          12,
          16,
          12,
          40 + bottomNavigationClearance,
        ),
        child: Column(
          children: [
            prompt,
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionSceneViewport extends StatelessWidget {
  const _QuestionSceneViewport({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Center(child: child),
      ),
    ),
  );
}

class _AnswerForm extends ConsumerStatefulWidget {
  const _AnswerForm({
    super.key,
    required this.question,
    required this.answerState,
    required this.routeContext,
  });

  final DailyQuestion question;
  final DailyQuestionAnswerState? answerState;
  final QuestionRouteContext routeContext;

  @override
  ConsumerState<_AnswerForm> createState() => _AnswerFormState();
}

class _AnswerFormState extends ConsumerState<_AnswerForm> {
  static const _maxAnswerLength = 500;
  static const _compactLayoutHeight = 480.0;
  static const _submitFailureMessage = '답변을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.';

  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  final _answerAreaKey = GlobalKey();
  var _isSubmitting = false;
  String? _submitErrorMessage;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _controller = TextEditingController(text: _initialText)
      ..addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant _AnswerForm oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.answerState?.myAnswerText != _initialText &&
        _controller.text != _initialText) {
      _controller.text = _initialText;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _initialText => widget.answerState?.myAnswerText ?? '';

  int get _characterCount => _controller.text.characters.length;

  bool get _canSubmit {
    final normalizedText = _controller.text.trim();
    return normalizedText.isNotEmpty &&
        _characterCount <= _maxAnswerLength &&
        !_isSubmitting;
  }

  @override
  Widget build(BuildContext context) {
    final page = _QuestionPageFrame(
      question: widget.question,
      onBackPressed: () => _goBackToQuestion(context, widget.routeContext),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final keyboardVisible = AppKeyboardVisibility.of(context);
          final compact =
              keyboardVisible || constraints.maxHeight < _compactLayoutHeight;
          final topPadding = compact ? 8.0 : 16.0;
          final spacing = compact ? 8.0 : 16.0;
          final promptBudget = math.max(
            0.0,
            constraints.maxHeight - topPadding - 12 - spacing - 120,
          );
          final landscape = AppLandscapeLayout.of(context).isLandscape;
          final prompt = QuestionAnswerPrompt(
            questionText: widget.question.questionText,
            compact: compact || (!landscape && promptBudget < 260),
            showGeneratedIndicator: _isAiGeneratedQuestion(widget.question),
            onGeneratedIndicatorPressed: _buildAiQuestionReportAction(
              context,
              widget.question,
            ),
          );
          final answer = Column(
            key: _answerAreaKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: AppAnswerInput(
                  presentation: AppAnswerInputPresentation.document,
                  controller: _controller,
                  focusNode: _focusNode,
                  expands: true,
                  minLines: null,
                  maxLines: null,
                  maxLength: _maxAnswerLength,
                  enforceMaxLength: false,
                  hintText: '답변 입력',
                ),
              ),
              if (_submitErrorMessage case final message?) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppTextStyles.homeCharacterLabel.copyWith(
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ],
          );
          if (landscape) {
            final contextContent = _QuestionSceneViewport(child: prompt);
            return AppLandscapePanes(
              primary: contextContent,
              secondary: answer,
              minimumPrimaryWidth: 240,
              minimumSecondaryWidth: 280,
              minimumHeight: 160,
              fallback: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    prompt,
                    const SizedBox(height: 16),
                    SizedBox(
                      height: math.max(120, constraints.maxHeight - 100),
                      child: answer,
                    ),
                  ],
                ),
              ),
            );
          }
          return Padding(
            padding: EdgeInsets.fromLTRB(12, topPadding, 12, 12),
            child: Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: promptBudget),
                  child: SingleChildScrollView(child: prompt),
                ),
                SizedBox(height: spacing),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: answer,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    return ListenableBuilder(
      listenable: _focusNode,
      child: page,
      builder: (context, child) => AppKeyboardAccessoryLayout(
        isActive: _focusNode.hasFocus,
        accessory: AppTextInputKeyboardAccessory(
          key: const Key('answer-save-bar'),
          presentation: AppKeyboardAccessoryPresentation.plain,
          characterCountKey: const Key('answer-character-count'),
          characterCount: _characterCount,
          maxLength: _maxAnswerLength,
          actionKey: const Key('answer-save-action'),
          actionLabel: '저장',
          loadingLabel: '저장 중',
          actionIcon: const Icon(Icons.check_rounded),
          actionTone: AppActionTone.brand,
          enabled: _canSubmit,
          isLoading: _isSubmitting,
          horizontalPadding: 32,
          onPressed: _submit,
        ),
        child: child!,
      ),
    );
  }

  void _onTextChanged() {
    setState(() {
      _submitErrorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (!_canSubmit) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitErrorMessage = null;
    });

    String? submitErrorMessage;
    try {
      await ref
          .read(questionAnswerSubmitControllerProvider.notifier)
          .submit(
            targetDate: widget.routeContext.targetDate,
            answerText: _controller.text,
          );
      if (!mounted) {
        return;
      }

      _goBackToQuestion(context, widget.routeContext);
      return;
    } catch (_) {
      submitErrorMessage = _submitFailureMessage;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isSubmitting = false;
      _submitErrorMessage = submitErrorMessage;
    });
  }
}

bool _isAiGeneratedQuestion(DailyQuestion question) {
  return question.questionSource == QuestionSource.ai;
}

VoidCallback? _buildAiQuestionReportAction(
  BuildContext context,
  DailyQuestion question,
) {
  if (!_isAiGeneratedQuestion(question)) {
    return null;
  }

  return () => showSafetyReportSheet(
    context: context,
    target: SafetyReportTarget(
      type: SafetyReportTargetType.aiQuestion,
      id: question.dailyQuestionId,
    ),
  );
}

class _CenteredLoader extends StatelessWidget {
  const _CenteredLoader();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox.square(
        dimension: 24,
        child: AppLoadingIndicator(radius: 8),
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.homeBodyMedium,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.homeCharacterLabel.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
