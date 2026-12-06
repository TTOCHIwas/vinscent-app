// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../ai/presentation/widgets/ai_question_feedback_section.dart';
import '../../../questions/data/daily_question.dart';
import '../../../questions/data/daily_question_answer_state.dart';
import '../../../questions/presentation/question_route_context.dart';
import '../../../questions/presentation/widgets/question_answer_sections.dart';
import '../../../questions/presentation/widgets/question_detail_title.dart';
import '../../../story_loops/data/story_loop_detail.dart';
import '../../../story_loops/data/story_loop_detail_state.dart';
import 'calendar_detail_date_header.dart';
import '../../../story_loops/presentation/widgets/story_card_detail_overlay.dart';
import 'calendar_story_card_stack.dart';

class CalendarStoryLoopDetail extends StatelessWidget {
  const CalendarStoryLoopDetail({
    super.key,
    required this.storyLoopState,
    this.currentUserId,
    this.showDateHeader = true,
  });

  final StoryLoopDetailState storyLoopState;
  final String? currentUserId;
  final bool showDateHeader;

  @override
  Widget build(BuildContext context) {
    return switch (storyLoopState) {
      LoadedStoryLoopDetailState(detail: final detail) => _LoadedDetailSection(
        detail: detail,
        currentUserId: currentUserId,
        showDateHeader: showDateHeader,
      ),
      EmptyStoryLoopDetailState(targetDate: final targetDate) =>
        _EmptyDetailSection(
          targetDate: targetDate,
          showDateHeader: showDateHeader,
        ),
      UnavailableStoryLoopDetailState(
        targetDate: final targetDate,
        reason: final reason,
      ) =>
        _UnavailableDetailSection(
          targetDate: targetDate,
          reason: reason,
          showDateHeader: showDateHeader,
        ),
    };
  }
}

class _LoadedDetailSection extends StatelessWidget {
  const _LoadedDetailSection({
    required this.detail,
    required this.showDateHeader,
    this.currentUserId,
  });

  final StoryLoopDetail detail;
  final String? currentUserId;
  final bool showDateHeader;

  @override
  Widget build(BuildContext context) {
    final question = detail.question;
    final tablet = AppPortraitLayout.of(context).isTablet;

    return SizedBox(
      key: const Key('calendar-story-detail-content'),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showDateHeader) CalendarDetailDateHeader(date: detail.coupleDate),
          if (detail.cards.isNotEmpty) ...[
            SizedBox(height: showDateHeader ? 24 : 4),
            CalendarStoryCardStack(
              cards: detail.cards,
              currentUserId: currentUserId,
              onCardOpen: (card, tag) => showStoryCardDetailOverlay(
                context: context,
                date: detail.coupleDate,
                card: card,
                transitionTag: tag,
                isMine:
                    currentUserId == null || card.authorUserId == currentUserId,
              ),
            ),
            SizedBox(height: tablet ? 40 : 32),
          ],
          if (question == null)
            _CardOnlyMessage(detail: detail)
          else ...[
            QuestionDetailTitle(
              textStyle: tablet
                  ? AppTypography.withFontSize(AppTextStyles.homeBodyMedium, 20)
                  : null,
              questionText: question.question.questionText,
              textAlign: TextAlign.start,
              semanticsLabel:
                  question.question.questionSource == QuestionSource.ai
                  ? 'AI 생성 질문: ${question.question.questionText}'
                  : null,
            ),
            SizedBox(height: tablet ? 24 : 20),
            QuestionAnswerOverview(
              answerState: question.answerState,
              displayStyle: QuestionAnswerDisplayStyle.plain,
              allowColumns: tablet,
              spacing: tablet ? 32 : 28,
              textStyles: tablet
                  ? QuestionAnswerTextStyles(
                      label: AppTextStyles.homeBodyMedium,
                      body: AppTypography.withFontSize(
                        AppTextStyles.homeBody,
                        18,
                      ),
                    )
                  : null,
              partnerHiddenMessage:
                  PartnerQuestionAnswerSection.historyHiddenMessage,
              onMyAnswerPressed: _buildQuestionPressed(
                context: context,
                detail: detail,
                answerState: question.answerState,
              ),
            ),
            if (question.answerState.hasBothAnswers)
              AiQuestionFeedbackSection(
                dailyQuestionId: question.question.dailyQuestionId,
                presentation: AiQuestionFeedbackPresentation.characterSpeech,
              ),
          ],
        ],
      ),
    );
  }

  VoidCallback? _buildQuestionPressed({
    required BuildContext context,
    required StoryLoopDetail detail,
    required DailyQuestionAnswerState? answerState,
  }) {
    if (!detail.canAnswerQuestion) {
      return null;
    }

    final routeContext = QuestionRouteContext(
      source: QuestionRouteSource.calendar,
      targetDate: detail.coupleDate,
    );
    final targetLocation = (answerState?.hasMyAnswer ?? false)
        ? routeContext.buildQuestionLocation()
        : routeContext.buildEditLocation();
    return () => context.go(targetLocation);
  }
}

class _EmptyDetailSection extends StatelessWidget {
  const _EmptyDetailSection({
    required this.targetDate,
    required this.showDateHeader,
  });

  final DateTime targetDate;
  final bool showDateHeader;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDateHeader) CalendarDetailDateHeader(date: targetDate),
        SizedBox(height: showDateHeader ? 32 : 12),
        const _StateMessage(
          title: '이 날의 질문 기록이 없어요',
          message: '질문이 생성된 날짜를 선택하면 기록을 볼 수 있어요',
        ),
      ],
    );
  }
}

class _UnavailableDetailSection extends StatelessWidget {
  const _UnavailableDetailSection({
    required this.targetDate,
    required this.reason,
    required this.showDateHeader,
  });

  final DateTime targetDate;
  final StoryLoopDetailUnavailableReason reason;
  final bool showDateHeader;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDateHeader) CalendarDetailDateHeader(date: targetDate),
        SizedBox(height: showDateHeader ? 32 : 12),
        _StateMessage(
          title: switch (reason) {
            StoryLoopDetailUnavailableReason.unavailable => '기록을 확인할 수 없어요',
            StoryLoopDetailUnavailableReason.beforeRelationshipStartDate =>
              '아직 기록이 없어요',
            StoryLoopDetailUnavailableReason.futureDate => '아직 열리지 않은 날짜예요',
          },
          message: switch (reason) {
            StoryLoopDetailUnavailableReason.unavailable =>
              '커플 연결과 시작일을 먼저 확인해 주세요',
            StoryLoopDetailUnavailableReason.beforeRelationshipStartDate =>
              '관계 시작일 이후의 기록만 확인할 수 있어요',
            StoryLoopDetailUnavailableReason.futureDate =>
              '오늘 이후 날짜의 기록은 아직 볼 수 없어요',
          },
        ),
      ],
    );
  }
}

class _CardOnlyMessage extends StatelessWidget {
  const _CardOnlyMessage({required this.detail});

  final StoryLoopDetail detail;

  @override
  Widget build(BuildContext context) {
    return _StateMessage(
      title: switch (detail.cardCount) {
        0 => '이 날의 질문 기록이 없어요',
        _ => '이 날은 카드만 남겼어요',
      },
      message: switch (detail.cardCount) {
        0 => '질문이 생성된 날짜를 선택하면 기록을 볼 수 있어요',
        _ => '질문과 별개로 남긴 카드 기록이에요',
      },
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
