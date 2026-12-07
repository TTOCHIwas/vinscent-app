import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/presentation/layout/app_landscape_layout.dart';

import '../../../core/presentation/navigation/app_shared_element.dart';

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
import '../../profile/application/profile_controller.dart';
import '../../safety/data/safety_report.dart';
import '../../safety/presentation/safety_report_sheet.dart';
import '../../story_loops/application/story_loop_detail_navigation_provider.dart';
import '../../story_loops/application/story_loop_detail_provider.dart';
import '../../story_loops/data/story_loop_card_detail.dart';
import '../../story_loops/data/story_loop_detail_state.dart';
import '../../story_loops/presentation/widgets/story_card_pair_layout.dart';
import '../../story_loops/presentation/widgets/story_card_detail_overlay.dart';
import '../../story_loops/presentation/widgets/story_card_preview_surface.dart';
import '../../story_loops/presentation/widgets/story_card_network_image.dart';
import '../application/question_answer_submit_controller.dart';
import '../application/daily_question_detail_provider.dart';
import '../application/question_detail_provider.dart';
import '../data/daily_question.dart';
import '../data/daily_question_answer_state.dart';
import '../data/question_detail_state.dart';
import 'question_route_context.dart';
import 'widgets/question_answer_prompt_row.dart';
import 'widgets/question_answer_sections.dart';
import 'widgets/question_detail_header.dart';
import 'widgets/question_detail_title.dart';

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
    final cards = _cardsFromStoryDetail(
      ref.watch(storyLoopDetailProvider(targetDate)),
    );
    final currentUserId = ref.watch(
      profileControllerProvider.select(
        (state) =>
            state.maybeWhen(data: (profile) => profile?.id, orElse: () => null),
      ),
    );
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
              cards: cards,
              currentUserId: currentUserId,
              showQuestionAsTitle:
                  questionState.answerState?.hasBothAnswers ?? false,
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

List<StoryLoopCardDetail> _cardsFromStoryDetail(
  AsyncValue<StoryLoopDetailState> state,
) {
  return switch (state.asData?.value) {
    LoadedStoryLoopDetailState(detail: final detail) => detail.cards,
    _ => const <StoryLoopCardDetail>[],
  };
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
    final cards = _cardsFromStoryDetail(
      ref.watch(storyLoopDetailProvider(routeContext.targetDate)),
    );
    final currentUserId = ref.watch(
      profileControllerProvider.select(
        (state) =>
            state.maybeWhen(data: (profile) => profile?.id, orElse: () => null),
      ),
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
                cards: cards,
                currentUserId: currentUserId,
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
  const _QuestionDetailContent({
    required this.question,
    required this.cards,
    required this.currentUserId,
    required this.showQuestionAsTitle,
    required this.child,
  });

  final DailyQuestion question;
  final List<StoryLoopCardDetail> cards;
  final String? currentUserId;
  final bool showQuestionAsTitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomNavigationClearance = math.max(
      MediaQuery.paddingOf(context).bottom,
      ShellFloatingDockScope.bottomOf(context),
    );
    final cardPair = _QuestionAnswerCardPair.fromCards(
      cards,
      currentUserId: currentUserId,
    );

    final contextContent = Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (cardPair.hasCard) ...[
          _QuestionAnswerCards(cardPair: cardPair, date: question.assignedDate),
          const SizedBox(height: 24),
        ],
        QuestionDetailTitle(
          questionText: question.questionText,
          showGeneratedIndicator: _isAiGeneratedQuestion(question),
          onGeneratedIndicatorPressed: _buildAiQuestionReportAction(
            context,
            question,
          ),
        ),
      ],
    );
    return AppLandscapePanes(
      primary: SingleChildScrollView(child: contextContent),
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (cardPair.hasCard) ...[
              _QuestionAnswerCards(
                cardPair: cardPair,
                date: question.assignedDate,
              ),
              SizedBox(height: showQuestionAsTitle ? 28 : 16),
            ],
            if (showQuestionAsTitle)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: QuestionDetailTitle(
                  questionText: question.questionText,
                  showGeneratedIndicator: _isAiGeneratedQuestion(question),
                  onGeneratedIndicatorPressed: _buildAiQuestionReportAction(
                    context,
                    question,
                  ),
                ),
              )
            else
              QuestionAnswerPromptRow(
                questionText: question.questionText,
                showGeneratedIndicator: _isAiGeneratedQuestion(question),
                onGeneratedIndicatorPressed: _buildAiQuestionReportAction(
                  context,
                  question,
                ),
              ),
            SizedBox(height: showQuestionAsTitle ? 28 : 16),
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

class _AnswerForm extends ConsumerStatefulWidget {
  const _AnswerForm({
    super.key,
    required this.question,
    required this.answerState,
    required this.routeContext,
    required this.cards,
    required this.currentUserId,
  });

  final DailyQuestion question;
  final DailyQuestionAnswerState? answerState;
  final QuestionRouteContext routeContext;
  final List<StoryLoopCardDetail> cards;
  final String? currentUserId;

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
    final cardPair = _QuestionAnswerCardPair.fromCards(
      widget.cards,
      currentUserId: widget.currentUserId,
    );
    final page = _QuestionPageFrame(
      question: widget.question,
      onBackPressed: () => _goBackToQuestion(context, widget.routeContext),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = AppPortraitLayout.of(context);
          final cardPairWidth = constraints.maxWidth.clamp(
            0.0,
            layout.cardPairWidth,
          );
          final cardHeight =
              (cardPairWidth - 16).clamp(0.0, double.infinity) / 2 / .8;
          final minimumHeight = layout.isTablet && cardPair.hasCard
              ? cardHeight + layout.characterExtent(96) + 240
              : _compactLayoutHeight;
          final compactLayout =
              constraints.hasBoundedHeight &&
              constraints.maxHeight < minimumHeight;
          final prompt = QuestionAnswerPromptRow(
            questionText: widget.question.questionText,
            compact: compactLayout,
            showGeneratedIndicator: _isAiGeneratedQuestion(widget.question),
            onGeneratedIndicatorPressed: _buildAiQuestionReportAction(
              context,
              widget.question,
            ),
          );

          if (AppLandscapeLayout.of(context).isLandscape) {
            final answer = Column(
              key: _answerAreaKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AppAnswerInput(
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
                if (_submitErrorMessage case final message?)
                  Text(
                    message,
                    style: AppTextStyles.homeCharacterLabel.copyWith(
                      color: Colors.redAccent,
                    ),
                  ),
              ],
            );
            final contextContent = SingleChildScrollView(
              child: Column(
                children: [
                  prompt,
                  if (cardPair.hasCard) ...[
                    const SizedBox(height: 16),
                    _QuestionAnswerCards(
                      cardPair: cardPair,
                      date: widget.question.assignedDate,
                    ),
                  ],
                ],
              ),
            );
            return AppLandscapePanes(
              primary: contextContent,
              secondary: answer,
              minimumPrimaryWidth: 240,
              minimumSecondaryWidth: 280,
              minimumHeight: 160,
              fallback: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  QuestionDetailTitle(
                    questionText: widget.question.questionText,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: math.max(120, constraints.maxHeight - 100),
                    child: answer,
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(12, compactLayout ? 8 : 16, 12, 12),
            child: Column(
              children: [
                if (!compactLayout && cardPair.hasCard) ...[
                  _QuestionAnswerCards(
                    cardPair: cardPair,
                    date: widget.question.assignedDate,
                  ),
                  const SizedBox(height: 16),
                ],
                if (layout.isTablet)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          (constraints.maxHeight -
                                  (!compactLayout && cardPair.hasCard
                                      ? cardHeight
                                      : 0) -
                                  156)
                              .clamp(0.0, 240.0),
                    ),
                    child: SingleChildScrollView(child: prompt),
                  )
                else
                  prompt,
                SizedBox(height: compactLayout ? 8 : 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: AppAnswerInput(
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
                        if (_submitErrorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _submitErrorMessage!,
                            style: AppTextStyles.homeCharacterLabel.copyWith(
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ],
                    ),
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

class _QuestionAnswerCards extends StatelessWidget {
  const _QuestionAnswerCards({required this.cardPair, required this.date});

  final _QuestionAnswerCardPair cardPair;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return StoryCardPairLayout(
      contentWidth: AppLandscapeLayout.of(context).isLandscape ? 640 : null,
      leftCardBuilder: cardPair.myCard == null
          ? null
          : (context, cardWidth) => _QuestionAnswerStoryCard(
              card: cardPair.myCard!,
              width: cardWidth,
              date: date,
              canReport: false,
            ),
      rightCardBuilder: cardPair.partnerCard == null
          ? null
          : (context, cardWidth) => _QuestionAnswerStoryCard(
              card: cardPair.partnerCard!,
              width: cardWidth,
              date: date,
              canReport: cardPair.canReportPartnerCard,
            ),
    );
  }
}

class _QuestionAnswerStoryCard extends StatelessWidget {
  const _QuestionAnswerStoryCard({
    required this.card,
    required this.width,
    required this.date,
    required this.canReport,
  });

  final StoryLoopCardDetail card;
  final double width;
  final DateTime date;
  final bool canReport;

  @override
  Widget build(BuildContext context) {
    final previewWidth = StoryCardPreviewSurface.widthInFourByFiveSlot(
      width,
      card.cardType,
      layoutVersion: card.layoutVersion,
    );
    return Center(
      child: AppSharedElementSource(
        key: ValueKey(card.id),
        builder: (context, tag) => StoryCardPreviewSurface(
          surfaceKey: ValueKey('question-answer-card-${card.id}'),
          previewUrl: card.previewUrl,
          imageProvider: storyCardSizedNetworkImage(
            previewPath: card.previewPath,
            previewUrl: card.previewUrl,
            sourceSize: card.cardType.previewSizeFor(card.layoutVersion),
            maximumLogicalSize: Size(
              previewWidth,
              previewWidth /
                  card.cardType.canvasAspectRatioFor(card.layoutVersion),
            ),
            pixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
          placeholderImageProvider: storyCardCachedPreviewImage(
            previewPath: card.previewPath,
            previewUrl: card.previewUrl,
          ),
          width: previewWidth,
          cardType: card.cardType,
          layoutVersion: card.layoutVersion,
          onTap: () => showStoryCardDetailOverlay(
            context: context,
            date: date,
            card: card,
            isMine: !canReport,
            transitionTag: tag,
          ),
          semanticsLabel: '스토리 카드',
        ),
      ),
    );
  }
}

class _QuestionAnswerCardPair {
  const _QuestionAnswerCardPair({
    this.myCard,
    this.partnerCard,
    this.canReportPartnerCard = false,
  });

  factory _QuestionAnswerCardPair.fromCards(
    List<StoryLoopCardDetail> cards, {
    required String? currentUserId,
  }) {
    final sortedCards = [...cards]
      ..sort((left, right) => left.submittedAt.compareTo(right.submittedAt));
    if (currentUserId == null) {
      return _QuestionAnswerCardPair(
        myCard: sortedCards.isEmpty ? null : sortedCards.first,
        partnerCard: sortedCards.length < 2 ? null : sortedCards[1],
      );
    }

    StoryLoopCardDetail? myCard;
    StoryLoopCardDetail? partnerCard;
    for (final card in sortedCards) {
      if (card.authorUserId == currentUserId) {
        myCard ??= card;
      } else {
        partnerCard ??= card;
      }
    }

    return _QuestionAnswerCardPair(
      myCard: myCard,
      partnerCard: partnerCard,
      canReportPartnerCard: partnerCard != null,
    );
  }

  final StoryLoopCardDetail? myCard;
  final StoryLoopCardDetail? partnerCard;
  final bool canReportPartnerCard;

  bool get hasCard => myCard != null || partnerCard != null;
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
