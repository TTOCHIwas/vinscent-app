import 'dart:async';
import 'dart:math' as math;

import '../../../core/presentation/layout/app_portrait_layout.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/navigation/app_interactive_page_entrance.dart';
import '../../../core/presentation/widgets/app_media_reveal.dart';
import '../../../core/presentation/widgets/character_speech_message.dart';
import '../../../core/questions/daily_question.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../app/application/app_foreground_session_controller.dart';
import '../../ai/application/ai_learning_controller.dart';
import '../../ai/application/ai_proactive_suggestion_controller.dart';
import '../../ai/application/ai_question_feedback_provider.dart';
import '../../ai/data/ai_learning_dashboard.dart';
import '../../ai/presentation/widgets/ai_generated_content_indicator.dart';
import '../../couple/application/couple_controller.dart';
import '../../couple/data/couple.dart';
import '../../profile/application/profile_controller.dart';
import '../../questions/presentation/question_route_context.dart';
import '../../questions/application/daily_question_detail_provider.dart';
import '../../questions/data/daily_question_detail_snapshot.dart';
import '../../recordings/application/couple_recording_overview_controller.dart';
import '../../safety/data/safety_report.dart';
import '../../safety/presentation/safety_report_sheet.dart';
import '../../story_loops/application/today_story_card_stacks_provider.dart';
import '../../story_loops/data/story_card_stack_preview.dart';
import '../../story_loops/data/today_story_card_stacks.dart';
import '../../story_loops/presentation/story_card_editor_route.dart';
import '../../story_loops/presentation/story_card_editor_page_builder.dart';
import '../../story_loops/presentation/widgets/story_card_stack_overlay.dart';
import '../../story_loops/presentation/widgets/story_card_preview_surface.dart';
import '../../story_loops/presentation/widgets/story_card_network_image.dart';
import '../application/home_card_entrance_history.dart';
import '../application/home_guide.dart';
import '../application/home_letters.dart';
import '../data/home_letter_repository.dart';
import 'widgets/home_foreground_portal.dart';
import 'widgets/home_hanging_story_cards.dart';
import 'widgets/home_letter.dart';
import 'widgets/home_guide_rotator.dart';
import 'widgets/home_shared_recording_scene.dart';
import 'widgets/home_stage_layout.dart';
import 'widgets/persistent_home_proactive_suggestion_presenter.dart';
import 'widgets/transient_home_feedback_presenter.dart';

const _homeStatusLoadError =
    '\ucee4\ud50c \uc815\ubcf4\ub97c \ubd88\ub7ec\uc624\uc9c0 \ubabb\ud588\uc5b4\uc694.';
const _homeStatusMissingCouple =
    '\ucee4\ud50c \uc815\ubcf4\ub97c \ucc3e\uc744 \uc218 \uc5c6\uc5b4\uc694.';
const _homeStatusArchivedNoDate =
    '\uae30\ub85d \ubcf4\uad00 \uc911\uc774\uc5d0\uc694';
const _homeStatusMissingStartDate =
    '\ucc98\uc74c \ub9cc\ub09c \ub0a0\uc744 \uba3c\uc800 \uc785\ub825\ud574 \uc8fc\uc138\uc694.';
const _homeStatusArchivedHeadline = '\uae30\ub85d \ubcf4\uad00 \uc911';
const _homeStoryCreateTooltip = '\uce74\ub4dc \uc791\uc131';
const _homeStoryCardSemantics = '\uc2a4\ud1a0\ub9ac \uce74\ub4dc';
const _homeStoryRetryTooltip = '\ub2e4\uc2dc \uc2dc\ub3c4';
const _homeFeedbackProcessingPrompt = '둘이 남긴 답을 읽고 있어. 잠깐만 기다려줘!';
const _homeFeedbackProcessingDuration = Duration(seconds: 3);
const _homeCharacterSetupPrompt = '우리 둘 만의 캐릭터를 그려주세요!';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(
      profileControllerProvider.select(
        (state) =>
            state.maybeWhen(data: (profile) => profile?.id, orElse: () => null),
      ),
    );
    final cardStacks = ref.watch(
      todayStoryCardStacksProvider.select((state) => state.asData?.value),
    );
    final canCreateCard =
        currentUserId != null &&
        cardStacks?.accessMode != CoupleAccessMode.archivedReadOnly &&
        cardStacks?.canCreateCard == true;

    return AppInteractivePageEntrance(
      key: const Key('home-card-creation-swipe-region'),
      enabled: canCreateCard,
      pageBuilder: ref.watch(storyCardEditorPageBuilderProvider),
      onCommit: (entrance) => unawaited(
        context.push<void>(storyCardEditorSwipeRightLocation, extra: entrance),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: const Column(
          children: [
            _CoupleStatus(),
            Expanded(child: _HomeStageLayout()),
          ],
        ),
      ),
    );
  }
}

class _HomeStageLayout extends StatefulWidget {
  const _HomeStageLayout();

  @override
  State<_HomeStageLayout> createState() => _HomeStageLayoutState();
}

class _HomeStageLayoutState extends State<_HomeStageLayout> {
  final _sceneKey = GlobalKey();

  @override
  Widget build(BuildContext context) =>
      _HomeStoryLoopPreview(scene: HomeSharedRecordingScene(key: _sceneKey));
}

class _CoupleStatus extends ConsumerWidget {
  const _CoupleStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couple = ref.watch(coupleControllerProvider);
    Widget padded(Widget child) => SizedBox(
      width: double.infinity,
      child: Padding(padding: const EdgeInsets.all(10), child: child),
    );

    return couple.when(
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) =>
          padded(const _CoupleStatusMessage(_homeStatusLoadError)),
      data: (couple) {
        if (couple == null) {
          return padded(const _CoupleStatusMessage(_homeStatusMissingCouple));
        }

        if (!couple.hasRelationshipStartDate) {
          return padded(
            Text(
              couple.isArchivedReadOnly
                  ? _homeStatusArchivedNoDate
                  : _homeStatusMissingStartDate,
              textAlign: TextAlign.end,
              style: AppTextStyles.homeBody.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          );
        }

        if (couple.isArchivedReadOnly) {
          return padded(
            const Align(
              alignment: Alignment.centerRight,
              child: Text(
                _homeStatusArchivedHeadline,
                style: AppTextStyles.homeBody,
              ),
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

class _CoupleStatusMessage extends StatelessWidget {
  const _CoupleStatusMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        message,
        textAlign: TextAlign.end,
        style: AppTextStyles.homeBody.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

class _HomeEmptyStage extends StatelessWidget {
  const _HomeEmptyStage({required this.scene, this.message});

  final Widget scene;
  final Widget? message;

  @override
  Widget build(BuildContext context) {
    return HomeStageLayout(
      bottomSpacing: 12,
      scene: scene,
      clothesline: const HomeStoryClothesline(),
      cardsBuilder: (_, _) => const SizedBox.shrink(),
      question: message,
    );
  }
}

class _HomeStoryLoopPreview extends ConsumerWidget {
  const _HomeStoryLoopPreview({required this.scene});

  final Widget scene;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(
      profileControllerProvider.select(
        (state) => state.maybeWhen(data: (value) => value, orElse: () => null),
      ),
    );
    final cardsAsync = ref.watch(todayStoryCardStacksProvider);
    final questionAsync = ref.watch(todayDailyQuestionProvider);
    final cards = cardsAsync.value;
    final question = questionAsync.value;
    final hasUnansweredQuestion =
        question != null && !question.answerState.hasMyAnswer;

    if ((!hasUnansweredQuestion && questionAsync.hasError) ||
        (question == null && cards == null && cardsAsync.hasError)) {
      return _HomeEmptyStage(
        scene: scene,
        message: IconButton(
          onPressed: () {
            ref.invalidate(todayStoryCardStacksProvider);
            ref.invalidate(todayDailyQuestionProvider);
          },
          tooltip: _homeStoryRetryTooltip,
          icon: const Icon(Icons.refresh_rounded),
        ),
      );
    }
    if (question == null &&
        cards == null &&
        (cardsAsync.isLoading || questionAsync.isLoading)) {
      return _HomeEmptyStage(scene: scene);
    }
    if (cards == null && question == null) {
      return _HomeEmptyStage(scene: scene);
    }

    return _ResolvedHomeStoryLoopPreview(
      scene: scene,
      cards: cards,
      question: question,
      currentUserId: profile?.id,
      isQuestionPending: questionAsync.isLoading,
    );
  }
}

class _ResolvedHomeStoryLoopPreview extends ConsumerWidget {
  const _ResolvedHomeStoryLoopPreview({
    required this.scene,
    required this.cards,
    required this.question,
    required this.currentUserId,
    this.isQuestionPending = false,
  });

  final TodayStoryCardStacks? cards;
  final Widget scene;
  final DailyQuestionDetailSnapshot? question;
  final String? currentUserId;
  final bool isQuestionPending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailyQuestion = question;
    final presentation = _HomeStoryLoopPresentation.fromSummary(
      cards: cards,
      question: dailyQuestion,
      currentUserId: currentUserId,
    );
    _HomeAiMessage? aiMessage;
    if (!isQuestionPending &&
        dailyQuestion != null &&
        dailyQuestion.answerState.hasMyAnswer &&
        dailyQuestion.answerState.partnerAnswerExists) {
      final feedbackState = ref
          .watch(
            aiQuestionFeedbackProvider(dailyQuestion.question.dailyQuestionId),
          )
          .maybeWhen(data: (state) => state, orElse: () => null);
      aiMessage = _HomeAiMessage.fromState(
        dailyQuestionId: dailyQuestion.question.dailyQuestionId,
        state: feedbackState,
      );
    }
    final characterPromptState = ref.watch(
      coupleControllerProvider.select(
        (state) => state.maybeWhen(
          data: (couple) => (
            needsSetup: couple?.needsCharacterSetupPrompt ?? false,
            canGuideRecording:
                couple?.isActive == true && couple?.hasCustomCharacter == true,
          ),
          orElse: () => (needsSetup: false, canGuideRecording: false),
        ),
      ),
    );
    final recordingGuideState = ref.watch(
      coupleRecordingOverviewControllerProvider.select(
        (state) => state.maybeWhen(
          data: (overview) => (
            isReady: overview != null,
            hasCurrentRecording: overview?.currentRecording != null,
            canSaveFirstRecording:
                overview != null &&
                overview.slotLimit > 0 &&
                overview.savedSlots.isEmpty,
          ),
          orElse: () => (
            isReady: false,
            hasCurrentRecording: false,
            canSaveFirstRecording: false,
          ),
        ),
      ),
    );
    final aiLearningState = ref.watch(
      aiLearningControllerProvider.select(
        (state) => state.maybeWhen(
          data: (dashboard) => (
            needsConsent:
                dashboard.progress.myConsent == AiConsentStatus.revoked,
            personalizationReady: dashboard.progress.personalizationEnabled,
          ),
          orElse: () => (needsConsent: false, personalizationReady: false),
        ),
      ),
    );
    final hasUnansweredQuestion = presentation.questionText != null;
    final characterGuideText =
        !isQuestionPending &&
            !hasUnansweredQuestion &&
            characterPromptState.needsSetup
        ? _homeCharacterSetupPrompt
        : null;
    final questionTargetLocation = characterGuideText == null
        ? presentation.questionTargetLocation
        : null;
    final visibleAiMessage = characterGuideText == null ? aiMessage : null;
    final featureGuides =
        !isQuestionPending &&
            characterGuideText == null &&
            visibleAiMessage == null &&
            presentation.questionText == null
        ? selectEligibleHomeGuides(
            canCreateCard:
                presentation.canAddCard && presentation.myStack == null,
            canRecord:
                characterPromptState.canGuideRecording &&
                dailyQuestion == null &&
                recordingGuideState.isReady,
            hasCurrentRecording: recordingGuideState.hasCurrentRecording,
            canSaveFirstRecording: recordingGuideState.canSaveFirstRecording,
            needsAiConsent: aiLearningState.needsConsent,
          )
        : const <HomeGuide>[];
    final foregroundSessionId = ref.watch(
      appForegroundSessionControllerProvider,
    );
    final proactiveRequest =
        !isQuestionPending &&
            currentUserId != null &&
            aiLearningState.personalizationReady &&
            characterGuideText == null &&
            presentation.questionText == null
        ? AiProactiveSuggestionRequest(
            userId: currentUserId!,
            sessionId: foregroundSessionId,
            contextDate: _dateKey(
              cards?.coupleDate ?? dailyQuestion?.coupleDate ?? DateTime.now(),
            ),
            hasCardToday: presentation.myStack != null,
          )
        : null;
    final proactiveSuggestion = proactiveRequest == null
        ? null
        : ref
              .watch(aiProactiveSuggestionProvider(proactiveRequest))
              .asData
              ?.value;

    return TransientHomeFeedbackPresenter(
      userId: currentUserId,
      dailyQuestionId: visibleAiMessage?.impressionId,
      feedbackText: visibleAiMessage?.text,
      visibleDuration:
          visibleAiMessage?.duration ??
          TransientHomeFeedbackPresenter.displayDuration,
      builder: (visibleFeedbackText, feedbackOpacity) {
        return HomeGuideRotator(
          guides: featureGuides,
          onGuideTap: (guide) => _openHomeGuide(context, guide),
          builder: (guide, guideOpacity, onGuideTap) {
            final canShowProactive =
                guide == null &&
                characterGuideText == null &&
                visibleFeedbackText == null &&
                presentation.questionText == null;
            final proactivePresentationId =
                proactiveSuggestion == null || proactiveRequest == null
                ? null
                : '${proactiveSuggestion.id}:'
                      '${proactiveRequest.contextDate}:'
                      '${proactiveRequest.sessionId}';
            return PersistentHomeProactiveSuggestionPresenter(
              presentationId: proactivePresentationId,
              suggestionText: proactiveSuggestion?.text,
              enabled: canShowProactive,
              beforeShow:
                  proactiveSuggestion == null || proactiveRequest == null
                  ? null
                  : () => ref
                        .read(aiProactiveSuggestionCoordinatorProvider)
                        .claimShown(proactiveRequest, proactiveSuggestion),
              onDismissed:
                  proactiveSuggestion == null || proactiveRequest == null
                  ? null
                  : () => ref
                        .read(aiProactiveSuggestionCoordinatorProvider)
                        .dismiss(proactiveRequest, proactiveSuggestion),
              builder: (visibleSuggestionText, dismissSuggestion) {
                final questionText =
                    presentation.questionText ??
                    characterGuideText ??
                    visibleFeedbackText ??
                    guide?.message ??
                    visibleSuggestionText;
                final bool questionIsAiGenerated;
                final SafetyReportTarget? questionReportTarget;
                if (presentation.questionText != null) {
                  questionIsAiGenerated = presentation.questionIsAiGenerated;
                  questionReportTarget = presentation.questionReportTarget;
                } else if (characterGuideText != null) {
                  questionIsAiGenerated = false;
                  questionReportTarget = null;
                } else if (visibleFeedbackText != null) {
                  questionIsAiGenerated =
                      visibleAiMessage?.isGenerated ?? false;
                  questionReportTarget = visibleAiMessage?.reportTarget;
                } else if (guide != null) {
                  questionIsAiGenerated = false;
                  questionReportTarget = null;
                } else {
                  questionIsAiGenerated = visibleSuggestionText != null;
                  questionReportTarget =
                      visibleSuggestionText == null ||
                          proactiveSuggestion == null
                      ? null
                      : SafetyReportTarget(
                          type: SafetyReportTargetType.aiProactiveSuggestion,
                          id: proactiveSuggestion.id,
                          contentSnapshot: visibleSuggestionText,
                        );
                }
                final questionOpacity = visibleFeedbackText != null
                    ? feedbackOpacity
                    : guide != null
                    ? guideOpacity
                    : 1.0;
                final onQuestionTap = visibleSuggestionText != null
                    ? null
                    : onGuideTap ??
                          (questionTargetLocation == null
                              ? null
                              : () => context.go(questionTargetLocation));
                final questionDismissibleKey =
                    visibleSuggestionText == null ||
                        proactivePresentationId == null
                    ? null
                    : ValueKey('home-proactive-$proactivePresentationId');

                return _HomeStoryLoopContent(
                  scene: scene,
                  myStack: presentation.myStack,
                  partnerStack: presentation.partnerStack,
                  questionText: questionText,
                  questionIsAiGenerated: questionIsAiGenerated,
                  questionReportTarget: questionReportTarget,
                  questionOpacity: questionOpacity,
                  canAddCard: presentation.canAddCard,
                  onAddCard: presentation.canAddCard
                      ? () => context.push(storyCardEditorLocation)
                      : null,
                  onQuestionTap: onQuestionTap,
                  questionDismissibleKey: questionDismissibleKey,
                  onQuestionDismissed: dismissSuggestion,
                  onCardTap: (stack, transitionTag) {
                    showStoryCardStackOverlay(
                      context: context,
                      date: cards!.coupleDate,
                      stack: stack,
                      transitionTag: transitionTag,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  void _openHomeGuide(BuildContext context, HomeGuide guide) {
    switch (guide.action) {
      case HomeGuideAction.none:
        return;
      case HomeGuideAction.openStoryEditor:
        context.push(storyCardEditorLocation);
      case HomeGuideAction.openRecordingLibrary:
        context.push('/home/recordings');
      case HomeGuideAction.openAi:
        context.go('/ai');
    }
  }
}

class _HomeAiMessage {
  const _HomeAiMessage({
    required this.impressionId,
    required this.text,
    required this.duration,
    required this.isGenerated,
    required this.reportTarget,
  });

  factory _HomeAiMessage.processing(String dailyQuestionId) {
    return _HomeAiMessage(
      impressionId: '$dailyQuestionId:processing',
      text: _homeFeedbackProcessingPrompt,
      duration: _homeFeedbackProcessingDuration,
      isGenerated: false,
      reportTarget: null,
    );
  }

  static _HomeAiMessage? fromState({
    required String dailyQuestionId,
    required AiQuestionFeedbackState? state,
  }) {
    return switch (state) {
      AiQuestionFeedbackProcessing() => _HomeAiMessage.processing(
        dailyQuestionId,
      ),
      AiQuestionFeedbackDelayed() => null,
      AiQuestionFeedbackFailed() => null,
      AiQuestionFeedbackPublished(feedback: final feedback) => _published(
        dailyQuestionId,
        feedback.feedbackText,
      ),
      AiQuestionFeedbackDisabled() || null => null,
    };
  }

  static _HomeAiMessage? _published(
    String dailyQuestionId,
    String feedbackText,
  ) {
    final normalizedText = feedbackText.trim();
    if (normalizedText.isEmpty) {
      return null;
    }

    return _HomeAiMessage(
      impressionId: dailyQuestionId,
      text: normalizedText,
      duration: TransientHomeFeedbackPresenter.displayDuration,
      isGenerated: true,
      reportTarget: SafetyReportTarget(
        type: SafetyReportTargetType.aiFeedback,
        id: dailyQuestionId,
      ),
    );
  }

  final String impressionId;
  final String text;
  final Duration duration;
  final bool isGenerated;
  final SafetyReportTarget? reportTarget;
}

class _HomeStoryLoopContent extends StatelessWidget {
  const _HomeStoryLoopContent({
    required this.scene,
    required this.myStack,
    required this.partnerStack,
    required this.questionText,
    required this.questionIsAiGenerated,
    required this.questionReportTarget,
    required this.questionOpacity,
    required this.canAddCard,
    required this.onAddCard,
    required this.onQuestionTap,
    required this.questionDismissibleKey,
    required this.onQuestionDismissed,
    required this.onCardTap,
  });

  final StoryCardStackPreview? myStack;
  final Widget scene;
  final StoryCardStackPreview? partnerStack;
  final String? questionText;
  final bool questionIsAiGenerated;
  final SafetyReportTarget? questionReportTarget;
  final double questionOpacity;
  final bool canAddCard;
  final VoidCallback? onAddCard;
  final VoidCallback? onQuestionTap;
  final Key? questionDismissibleKey;
  final VoidCallback? onQuestionDismissed;
  final void Function(StoryCardStackPreview stack, Object transitionTag)
  onCardTap;

  @override
  Widget build(BuildContext context) {
    final questionText = this.questionText;
    return HomeStageLayout(
      bottomSpacing: 12,
      scene: scene,
      clothesline: const HomeStoryClothesline(),
      cardsBuilder: (context, layout) => _HomeStoryEntry(
        layout: layout,
        myStack: myStack,
        partnerStack: partnerStack,
        canAddCard: canAddCard,
        onAddCard: onAddCard,
        onCardTap: onCardTap,
      ),
      question: questionText == null
          ? null
          : _HomeQuestionAction(
              questionText: questionText,
              isAiGenerated: questionIsAiGenerated,
              reportTarget: questionReportTarget,
              opacity: questionOpacity,
              onTap: onQuestionTap,
              dismissibleKey: questionDismissibleKey,
              onDismissed: onQuestionDismissed,
            ),
    );
  }
}

class _HomeStoryEntry extends ConsumerWidget {
  const _HomeStoryEntry({
    required this.layout,
    required this.myStack,
    required this.partnerStack,
    required this.canAddCard,
    required this.onAddCard,
    required this.onCardTap,
  });

  final StoryCardStackPreview? myStack;
  final HomeStageCardLayout layout;
  final StoryCardStackPreview? partnerStack;
  final bool canAddCard;
  final VoidCallback? onAddCard;
  final void Function(StoryCardStackPreview stack, Object transitionTag)
  onCardTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myStack = this.myStack;
    final partnerStack = this.partnerStack;
    final letters =
        ref.watch(homeLettersProvider).asData?.value ?? const <HomeLetter>[];
    final covered = letters.isNotEmpty;
    final content = HomeHangingStoryCards(
      key: const Key('home-story-line'),
      size: HomeHangingStoryCardSize.standard,
      showClothesline: false,
      deferClothespins: true,
      homeLayout: layout,
      leftCardBuilder: myStack == null && !canAddCard && letters.isEmpty
          ? null
          : (_, cardWidth) {
              final card = myStack == null
                  ? canAddCard && !covered
                        ? _HomeStoryAddButton(
                            onPressed: onAddCard,
                            hangingSlotWidth: cardWidth,
                          )
                        : null
                  : _HomeStoryCardStackThumbnail(
                      stack: myStack,
                      showClothespin: !covered,
                      width: cardWidth,
                      entranceMotion: AppMediaRevealMotion.slideFromLeft,
                      onTap: (tag) => onCardTap(myStack, tag),
                      onAddCard: canAddCard && !covered ? onAddCard : null,
                    );
              if (letters.isEmpty) return card!;
              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  if (card != null) IgnorePointer(child: card),
                  HomeLetterEnvelope(
                    width: cardWidth,
                    count: letters.length,
                    onTap: () => openHomeLetter(context, ref, letters),
                  ),
                ],
              );
            },
      rightCardBuilder: partnerStack == null
          ? null
          : (context, cardWidth) => _HomeStoryCardStackThumbnail(
              stack: partnerStack,
              width: cardWidth,
              entranceMotion: AppMediaRevealMotion.slideFromRight,
              onTap: (tag) => onCardTap(partnerStack, tag),
            ),
    );

    return content;
  }
}

class _HomeStoryAddButton extends StatelessWidget {
  const _HomeStoryAddButton({
    required this.onPressed,
    this.besideCardStack = false,
    this.hangingSlotWidth,
  });

  static const besideCardStackSize = 44.0;
  static const besideCardStackHaloSize = 44.0;

  final VoidCallback? onPressed;
  final bool besideCardStack;
  final double? hangingSlotWidth;

  @override
  Widget build(BuildContext context) {
    final size = besideCardStack ? besideCardStackSize : 56.0;
    final portalSize = besideCardStack ? besideCardStackHaloSize : size;
    final attachment = besideCardStack
        ? null
        : HomeHangingCardAttachment.maybeOf(context);
    final button = IconButton(
      key: const Key('home-story-add-button'),
      onPressed: onPressed,
      tooltip: _homeStoryCreateTooltip,
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        padding: EdgeInsets.zero,
        backgroundColor: besideCardStack
            ? AppColors.white
            : AppColors.actionPrimary,
        foregroundColor: besideCardStack
            ? AppColors.textPrimary
            : AppColors.textInverse,
        shape: const CircleBorder(),
      ),
      icon: Icon(Icons.add_rounded, size: besideCardStack ? 26 : 28),
    );

    return HomeForegroundPortal(
      portalKey: const Key('home-story-add-foreground'),
      layoutKey: besideCardStack,
      placeholder: SizedBox.square(dimension: portalSize),
      child: besideCardStack
          ? DecoratedBox(
              key: const Key('home-story-add-halo'),
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
              child: button,
            )
          : Stack(
              clipBehavior: Clip.none,
              children: [
                button,
                if (attachment != null)
                  attachment.pin(
                    key: const Key('home-story-add-clothespin'),
                    contentInset: Offset(
                      ((hangingSlotWidth ?? size) - size) / 2,
                      0,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _HomeQuestionAction extends StatelessWidget {
  const _HomeQuestionAction({
    required this.questionText,
    required this.isAiGenerated,
    required this.reportTarget,
    required this.opacity,
    required this.onTap,
    required this.dismissibleKey,
    required this.onDismissed,
  });

  final String questionText;
  final bool isAiGenerated;
  final SafetyReportTarget? reportTarget;
  final double opacity;
  final VoidCallback? onTap;
  final Key? dismissibleKey;
  final VoidCallback? onDismissed;

  @override
  Widget build(BuildContext context) {
    final message = AnimatedOpacity(
      key: const Key('home-question-opacity'),
      opacity: opacity,
      duration: TransientHomeFeedbackPresenter.fadeDuration,
      curve: Curves.easeOut,
      child: _HomeQuestionMessage(
        questionText: questionText,
        isAiGenerated: isAiGenerated,
        reportTarget: reportTarget,
        onTap: onTap,
        actionKey: const Key('home-question-action'),
        messageKey: const Key('home-question-speech-bubble'),
      ),
    );
    final dismissibleKey = this.dismissibleKey;
    final onDismissed = this.onDismissed;

    return HomeForegroundPortal(
      portalKey: const Key('home-question-foreground'),
      layoutKey: (questionText, isAiGenerated),
      placeholder: IgnorePointer(
        child: Opacity(
          opacity: 0,
          child: _HomeQuestionMessage(
            questionText: questionText,
            isAiGenerated: isAiGenerated,
            reportTarget: reportTarget,
          ),
        ),
      ),
      child: dismissibleKey == null || onDismissed == null
          ? message
          : Dismissible(
              key: dismissibleKey,
              direction: DismissDirection.horizontal,
              dismissThresholds: const {
                DismissDirection.startToEnd: 0.3,
                DismissDirection.endToStart: 0.3,
              },
              movementDuration: const Duration(milliseconds: 180),
              resizeDuration: null,
              onDismissed: (_) => onDismissed(),
              child: message,
            ),
    );
  }
}

class _HomeQuestionMessage extends StatelessWidget {
  const _HomeQuestionMessage({
    required this.questionText,
    this.isAiGenerated = false,
    this.reportTarget,
    this.onTap,
    this.actionKey,
    this.messageKey,
  });

  final String questionText;
  final bool isAiGenerated;
  final SafetyReportTarget? reportTarget;
  final VoidCallback? onTap;
  final Key? actionKey;
  final Key? messageKey;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: actionKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: ConstrainedBox(
          key: messageKey,
          constraints: BoxConstraints(
            maxWidth: AppPortraitLayout.of(context)
                .contentWidth(320, maximum: 720),
          ),
          child: Align(
            alignment: Alignment.center,
            heightFactor: 1,
            child: AiGeneratedContent(
              bodyAlignment: Alignment.topCenter,
              showIndicator: isAiGenerated,
              onReportPressed: reportTarget == null
                  ? null
                  : () => showSafetyReportSheet(
                      context: context,
                      target: reportTarget!,
                    ),
              child: CharacterSpeechMessage(
                speechText: questionText,
                maxWidth: AppPortraitLayout.of(context)
                    .contentWidth(320, maximum: 720),
                textStyle: AppPortraitLayout.of(context).isTablet
                    ? AppTextStyles.homeQuestionBubble.copyWith(fontSize: 20)
                    : AppTextStyles.homeQuestionBubble,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeStoryCardStackThumbnail extends ConsumerStatefulWidget {
  const _HomeStoryCardStackThumbnail({
    this.showClothespin = true,
    required this.stack,
    required this.width,
    required this.onTap,
    required this.entranceMotion,
    this.onAddCard,
  });

  final StoryCardStackPreview stack;
  final bool showClothespin;
  final double width;
  final ValueChanged<Object>? onTap;
  final AppMediaRevealMotion entranceMotion;
  final VoidCallback? onAddCard;

  @override
  ConsumerState<_HomeStoryCardStackThumbnail> createState() =>
      _HomeStoryCardStackThumbnailState();
}

class _HomeStoryCardStackThumbnailState
    extends ConsumerState<_HomeStoryCardStackThumbnail> {
  late String _identity;
  late bool _animateEntrance;
  final Object _transitionTag = Object();

  @override
  void initState() {
    super.initState();
    _prepareEntrance();
  }

  void _prepareEntrance() {
    final card = widget.stack.latestCard;
    _identity = '${card.id}/${card.previewPath}';
    _animateEntrance = !ref
        .read(homeCardEntranceHistoryProvider)
        .hasPresented(_identity);
  }

  @override
  void didUpdateWidget(_HomeStoryCardStackThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    final card = widget.stack.latestCard;
    if (_identity != '${card.id}/${card.previewPath}') _prepareEntrance();
  }

  static const _backLayerStyles = [
    _HomeStoryCardBackLayerStyle(offset: Offset(-2.5, 1.5), angle: -0.026),
    _HomeStoryCardBackLayerStyle(offset: Offset(4, -1), angle: 0.035),
  ];

  @override
  Widget build(BuildContext context) {
    final card = widget.stack.latestCard;
    final attachment = HomeHangingCardAttachment.maybeOf(context);
    final layerCount = widget.stack.cardCount.clamp(1, 3);
    final slotWidth = math.max(0.0, widget.width - 5);
    final previewWidth = StoryCardPreviewSurface.widthInFourByFiveSlot(
      slotWidth,
      card.cardType,
      layoutVersion: card.layoutVersion,
    );
    final cacheSize = HomeHangingStoryCards.previewCacheSize(
      card.canvasAspectRatio,
      standardCardWidth: widget.width,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 5, right: 5),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          StoryCardPreviewSurface(
            key: ValueKey(_identity),
            surfaceKey: Key('home-story-card-${card.id}'),
            previewUrl: card.previewUrl,
            width: previewWidth,
            cardType: card.cardType,
            layoutVersion: card.layoutVersion,
            showShadow: false,
            onTap: () => widget.onTap?.call(_transitionTag),
            transitionTag: _transitionTag,
            semanticsLabel:
                '$_homeStoryCardSemantics, ${widget.stack.cardCount}장',
            imageProvider: homeStoryCardNetworkImage(
              card: card,
              maximumLogicalSize: cacheSize,
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
            ),
            cacheLogicalSize: cacheSize,
            gaplessPlayback: true,
            animateReveal: _animateEntrance,
            onImageReady: () => ref
                .read(homeCardEntranceHistoryProvider)
                .markPresented(_identity),
            loadingBuilder: (_) => const SizedBox.expand(),
            revealMotion: widget.entranceMotion,
            surfaceBuilder: (context, surface) => Stack(
              clipBehavior: Clip.none,
              children: [
                for (var depth = layerCount - 1; depth > 0; depth--)
                  Transform.translate(
                    offset: _backLayerStyles[depth - 1].offset,
                    child: Transform.rotate(
                      key: Key('home-story-card-${card.id}-stack-layer-$depth'),
                      angle: _backLayerStyles[depth - 1].angle,
                      child: Container(
                        width: previewWidth,
                        height: previewWidth / card.canvasAspectRatio,
                        decoration: const BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.all(
                            Radius.circular(
                              StoryCardPreviewSurface.defaultCornerRadius,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x1F000000),
                              blurRadius: 7,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                DecoratedBox(
                  key: Key('home-story-card-${card.id}-border'),
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.settingsDivider),
                    borderRadius: BorderRadius.circular(
                      StoryCardPreviewSurface.defaultCornerRadius,
                    ),
                  ),
                  child: surface,
                ),
                if (widget.showClothespin && attachment != null)
                  attachment.pin(
                    key: Key('home-story-card-${card.id}-clothespin'),
                    contentInset: const Offset(0, 5),
                  ),
                if (widget.onAddCard != null)
                  Positioned(
                    right: math.min(8, math.max(0, (previewWidth - 44) / 2)),
                    bottom: 8,
                    child: _HomeStoryAddButton(
                      onPressed: widget.onAddCard,
                      besideCardStack: true,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeStoryCardBackLayerStyle {
  const _HomeStoryCardBackLayerStyle({
    required this.offset,
    required this.angle,
  });

  final Offset offset;
  final double angle;
}

String _dateKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

class _HomeStoryLoopPresentation {
  const _HomeStoryLoopPresentation({
    required this.myStack,
    required this.partnerStack,
    required this.questionText,
    required this.questionIsAiGenerated,
    required this.questionReportTarget,
    required this.canAddCard,
    required this.questionTargetLocation,
  });

  final StoryCardStackPreview? myStack;
  final StoryCardStackPreview? partnerStack;
  final String? questionText;
  final bool questionIsAiGenerated;
  final SafetyReportTarget? questionReportTarget;
  final bool canAddCard;
  final String? questionTargetLocation;

  factory _HomeStoryLoopPresentation.fromSummary({
    required TodayStoryCardStacks? cards,
    required DailyQuestionDetailSnapshot? question,
    required String? currentUserId,
  }) {
    final myStack = cards?.myStack;
    final partnerStack = cards?.partnerStack;
    final isArchived =
        (cards?.accessMode ?? question?.accessMode) ==
        CoupleAccessMode.archivedReadOnly;
    final canAddCard =
        !isArchived && currentUserId != null && cards?.canCreateCard == true;
    final answerState = question?.answerState;
    final questionText = answerState?.hasMyAnswer == true
        ? null
        : question?.question.questionText;

    return _HomeStoryLoopPresentation(
      myStack: myStack,
      partnerStack: partnerStack,
      questionText: questionText,
      questionIsAiGenerated:
          questionText != null &&
          question != null &&
          !question.answerState.hasMyAnswer &&
          question.question.questionSource == QuestionSource.ai,
      questionReportTarget:
          questionText != null &&
              question != null &&
              !question.answerState.hasMyAnswer &&
              question.question.questionSource == QuestionSource.ai
          ? SafetyReportTarget(
              type: SafetyReportTargetType.aiQuestion,
              id: question.question.dailyQuestionId,
            )
          : null,
      canAddCard: canAddCard,
      questionTargetLocation: question == null
          ? null
          : _questionTargetLocation(question, isArchived: isArchived),
    );
  }

  static String _questionTargetLocation(
    DailyQuestionDetailSnapshot question, {
    required bool isArchived,
  }) {
    final routeContext = const QuestionRouteContext(
      source: QuestionRouteSource.home,
    );
    return isArchived || question.answerState.hasMyAnswer
        ? routeContext.buildQuestionLocation()
        : routeContext.buildEditLocation();
  }
}
