// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/features/ai/data/ai_learning_dashboard.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_story_card_stack.dart';
import 'package:vinscent/features/calendar/data/public_holiday.dart';
import 'package:vinscent/features/questions/presentation/widgets/question_answer_prompt_row.dart';
import 'package:vinscent/features/questions/presentation/widgets/question_answer_sections.dart';
import 'package:vinscent/features/questions/presentation/widgets/question_detail_title.dart';
import 'package:vinscent/features/safety/data/safety_report.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_item.dart';
import 'package:vinscent/features/story_loops/data/story_loop_card_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_status.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';

import '../../../support/story_loop_fixtures.dart';
import '../../../support/text_finders.dart';
import 'calendar_screen_test_support.dart';

void main() {
  final window = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .implicitView!;
  setUp(() {
    window.devicePixelRatio = 1;
    window.physicalSize = const Size(560, 600);
  });
  tearDown(() {
    window.resetPhysicalSize();
    window.resetDevicePixelRatio();
  });

  testWidgets('선택한 공휴일 이름을 상세 날짜 헤더에만 표시한다', (tester) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      initialDate: DateTime(2026, 5, 5),
      publicHolidays: [
        PublicHoliday(
          region: PublicHolidayRegion.southKorea,
          date: DateTime(2026, 5, 5),
          names: const ['어린이날'],
        ),
      ],
    );

    expect(find.text('어린이날'), findsOneWidget);
    expect(
      find.byKey(const Key('calendar-detail-holiday-label')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('calendar-schedule-section')), findsNothing);
  });

  testWidgets('fetches selected past date and shows story loop detail', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 5): completedDetail},
    );
    await pumpCalendar(
      tester,
      repository: repository,
      aiFeedbacks: {
        'daily-question-id': AiQuestionFeedback(
          dailyQuestionId: 'daily-question-id',
          feedbackText: '둘 다 소중한 대상을 바로 떠올렸네',
          publishedAt: DateTime.utc(2026, 5, 5, 12),
        ),
      },
    );

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 5),
    ]);
    expect(find.text('5월 5일'), findsOneWidget);
    expect(find.text('2026 · 화요일'), findsOneWidget);
    final cardStack = find.byType(CalendarStoryCardStack);
    expect(cardStack, findsOneWidget);
    expect(
      find.descendant(
        of: cardStack,
        matching: find.byType(StoryCardPreviewSurface),
      ),
      findsNWidgets(2),
    );
    expect(framedDecorations(tester, cardStack), hasLength(2));
    final myCard = find.byKey(const ValueKey('calendar-story-card-card-2'));
    final partnerCard = find.byKey(
      const ValueKey('calendar-story-card-card-1'),
    );
    expect(myCard, findsOneWidget);
    expect(partnerCard, findsOneWidget);
    final myCardRect = tester.getRect(myCard);
    final partnerCardRect = tester.getRect(partnerCard);
    expect(myCardRect.right, lessThanOrEqualTo(partnerCardRect.left));
    expect(myCardRect.top, partnerCardRect.top);
    final detailContent = find.byKey(
      const Key('calendar-story-detail-content'),
    );
    final detailContentRect = tester.getRect(detailContent);
    expect(myCardRect.left, closeTo(detailContentRect.left, 0.5));
    expect(partnerCardRect.right, closeTo(detailContentRect.right, 0.5));
    expect(
      find.descendant(of: cardStack, matching: find.byType(Transform)),
      findsNothing,
    );
    expect(find.byIcon(Icons.image_outlined), findsNothing);
    expect(find.byIcon(Icons.brush_outlined), findsNothing);
    expect(find.byIcon(Icons.text_fields), findsNothing);
    expect(
      circularDecorations(
        tester,
        find.byKey(
          const ValueKey('calendar-month-story-cell-empty-2026-05-05'),
        ),
      ).map((decoration) => decoration.color),
      contains(AppColors.actionPrimary),
    );
    expect(find.text('history question'), findsOneWidget);
    expect(find.byKey(const Key('question-detail-title')), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(QuestionDetailTitle)).dy -
          tester.getBottomLeft(cardStack).dy,
      closeTo(32, 0.01),
    );
    expect(find.byType(QuestionAnswerPromptRow), findsNothing);
    expect(find.byKey(const Key('calendar-schedule-section')), findsNothing);
    expect(find.byKey(const Key('calendar-story-section')), findsOneWidget);
    expect(find.text('우리 기록'), findsOneWidget);
    final scrollView = find.byKey(const Key('calendar-scroll-view'));
    expect(tester.getSize(detailContent).width, 520);
    expect(
      tester.getCenter(detailContent).dx,
      closeTo(tester.getCenter(scrollView).dx, 0.5),
    );
    final questionTitle = tester.widget<QuestionDetailTitle>(
      find.byType(QuestionDetailTitle),
    );
    expect(questionTitle.textAlign, TextAlign.start);
    final answerOverview = tester.widget<QuestionAnswerOverview>(
      find.byType(QuestionAnswerOverview),
    );
    expect(answerOverview.displayStyle, QuestionAnswerDisplayStyle.plain);
    expect(
      find.byKey(const Key('question-answer-grouped-surface')),
      findsNothing,
    );
    expect(find.text('my answer'), findsOneWidget);
    expect(find.text('partner answer'), findsOneWidget);
    expect(find.text('종합'), findsNothing);
    expect(find.text('AI의 한마디'), findsNothing);
    expect(
      find.byKey(const Key('ai-question-feedback-character')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('ai-question-feedback-prompt')),
      findsOneWidget,
    );
    final feedbackCharacterRect = tester.getRect(
      find.byKey(const Key('ai-question-feedback-character')),
    );
    final feedbackMessageRect = tester.getRect(
      find.byKey(const Key('ai-question-feedback-prompt')),
    );
    final feedbackAreaRect = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('ai-question-feedback')),
        matching: find.byKey(const Key('character-speech-message-area')),
      ),
    );
    expect(feedbackCharacterRect.right, lessThan(feedbackMessageRect.left));
    expect(
      (feedbackCharacterRect.left + feedbackAreaRect.right) / 2,
      closeTo(tester.getCenter(detailContent).dx, 0.5),
    );
    expect(findTextIgnoringWordJoiners('둘 다 소중한 대상을 바로 떠올렸네'), findsOneWidget);
    expect(find.text('그 날의 표현 횟수'), findsNothing);
  });

  for (final scale in [1.0, 1.5]) {
    testWidgets('cardless detail starts at the content top at scale $scale', (
      tester,
    ) async {
      final date = DateTime(2026, 5, 5);
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(
          details: {
            date: sampleStoryLoopDetail(
              coupleDate: date,
              canEditStory: false,
              canAnswerQuestion: false,
              cardCount: 0,
              cards: const [],
              question: completedDetail.question,
            ),
          },
        ),
        initialDate: date,
        textScaleFactor: scale,
      );

      expect(find.byType(CalendarStoryCardStack), findsNothing);
      final question = tester.getRect(find.byType(QuestionDetailTitle));
      final content = tester.getRect(
        find.byKey(const Key('calendar-story-detail-content')),
      );
      final sectionTitle = tester.getRect(find.text('우리 기록'));
      expect(question.top, closeTo(content.top, 0.01));
      expect(question.top - sectionTitle.bottom, closeTo(18, 0.01));
      expect(find.text('my answer'), findsOneWidget);
      expect(find.text('partner answer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('reports an AI-generated question from calendar detail', (
    tester,
  ) async {
    final safetyRepository = FakeSafetyReportRepository();
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 5): aiCompletedDetail},
    );
    await pumpCalendar(
      tester,
      repository: repository,
      safetyReportRepository: safetyRepository,
    );

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();
    await scrollCalendarUp(tester);
    await scrollCalendarUp(tester);
    final indicator = find.byKey(const Key('ai-generated-content-indicator'));
    await tester.ensureVisible(indicator);
    await tester.pumpAndSettle();
    final questionTitle = find.byType(QuestionDetailTitle);
    final generatedBadge = find.byKey(const Key('ai-generated-content-badge'));
    final renderedQuestion = find.byKey(const Key('question-detail-title'));
    expect(
      tester.widget<QuestionDetailTitle>(questionTitle).textAlign,
      TextAlign.start,
    );
    expect(
      tester.getRect(generatedBadge).center.dy,
      closeTo(tester.getRect(find.text('우리 기록')).center.dy, 0.01),
    );
    expect(
      tester.getRect(renderedQuestion).top,
      greaterThan(tester.getRect(indicator).bottom),
    );
    await tester.tap(indicator);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-generated-content-report')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('safety-report-reason-unsafeAi')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('safety-report-submit')));
    await tester.tap(find.byKey(const Key('safety-report-submit')));
    await tester.pumpAndSettle();

    expect(
      safetyRepository.requests.single.target,
      const SafetyReportTarget(
        type: SafetyReportTargetType.aiQuestion,
        id: 'ai-daily-question-id',
      ),
    );
  });

  for (final cardCount in [0, 2]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets(
        'AI record heading stays inline with $cardCount cards at scale $scale',
        (tester) async {
          final date = DateTime(2026, 5, 5);
          await pumpCalendar(
            tester,
            repository: FakeStoryLoopReadRepository(
              details: {
                date: sampleStoryLoopDetail(
                  coupleDate: date,
                  cardCount: cardCount,
                  cards: completedDetail.cards.take(cardCount).toList(),
                  question: aiCompletedDetail.question,
                  canEditStory: false,
                  canAnswerQuestion: false,
                ),
              },
            ),
            initialDate: date,
            textScaleFactor: scale,
          );

          final heading = tester.getRect(find.text('우리 기록'));
          final badge = tester.getRect(
            find.byKey(const Key('ai-generated-content-badge')),
          );
          final infoIcon = tester.getRect(
            find.byKey(const Key('ai-generated-content-info-icon')),
          );
          final infoButton = tester.getRect(
            find.byKey(const Key('ai-generated-content-indicator')),
          );
          final question = find.byType(QuestionDetailTitle);
          expect(badge.center.dy, closeTo(heading.center.dy, 0.01));
          expect(infoIcon.center.dy, closeTo(badge.center.dy, 0.01));
          expect(badge.left, greaterThan(heading.right));
          expect(infoButton.size, const Size.square(44));
          expect(
            find.descendant(
              of: question,
              matching: find.byKey(const Key('ai-generated-content-indicator')),
            ),
            findsNothing,
          );
          if (cardCount == 0) {
            expect(
              tester.getTopLeft(question).dy - infoButton.bottom,
              closeTo(18, 0.01),
            );
            expect(
              tester
                  .getTopLeft(find.byKey(const Key('question-detail-title')))
                  .dy,
              closeTo(tester.getTopLeft(question).dy, 0.01),
            );
          } else {
            expect(
              tester.getTopLeft(question).dy -
                  tester.getBottomLeft(find.byType(CalendarStoryCardStack)).dy,
              closeTo(32, 0.01),
            );
          }
          final text = tester.widget<Text>(
            find.descendant(of: question, matching: find.byType(Text)),
          );
          expect(text.semanticsLabel, startsWith('AI 생성 질문:'));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('opens a selected history card in the shared detail overlay', (
    tester,
  ) async {
    final selectedCard = completedDetail.cards[1];
    final newerCard = sampleDetailCard(
      id: 'card-3',
      authorUserId: selectedCard.authorUserId,
      submittedAt: DateTime(2026, 5, 5, 9, 20),
    );
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 5): completedDetail},
    );
    await pumpCalendar(
      tester,
      repository: repository,
      storyCardStackItems: [
        _stackItem(selectedCard, position: 1),
        _stackItem(newerCard, position: 2),
      ],
    );

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('calendar-story-card-card-2'));
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('story-card-stack-overlay')), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.byKey(const Key('story-card-stack-card-2')), findsOneWidget);
  });

  testWidgets('separates schedules and shared records in date detail', (
    tester,
  ) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(
        details: {DateTime(2026, 5, 5): completedDetail},
      ),
      initialDate: DateTime(2026, 5, 5),
      calendarEvents: [
        calendarEvent(
          id: 'shared-event',
          title: '함께 보는 일정',
          date: DateTime(2026, 5, 5),
        ),
      ],
    );

    final scheduleSection = find.byKey(const Key('calendar-schedule-section'));
    final storySection = find.byKey(const Key('calendar-story-section'));

    expect(scheduleSection, findsOneWidget);
    expect(storySection, findsOneWidget);
    expect(
      find.descendant(of: scheduleSection, matching: find.text('일정')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: storySection, matching: find.text('우리 기록')),
      findsOneWidget,
    );
    expect(
      tester.getRect(scheduleSection).bottom,
      lessThan(tester.getRect(storySection).top),
    );
  });

  testWidgets('reports a partner-updated calendar event', (tester) async {
    final safetyRepository = FakeSafetyReportRepository();
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      initialDate: DateTime(2026, 5, 5),
      calendarEvents: [
        calendarEvent(
          id: 'partner-event',
          title: 'Partner event',
          date: DateTime(2026, 5, 5),
          createdByUserId: 'user-a',
          updatedByUserId: 'user-a',
        ),
      ],
      safetyReportRepository: safetyRepository,
    );

    final partnerEventMenu = find.byKey(
      const Key('calendar-event-menu-partner-event'),
    );
    await tester.ensureVisible(partnerEventMenu);
    await tester.pumpAndSettle();
    await tester.tap(partnerEventMenu);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('calendar-event-action-report-partner-event')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const Key('calendar-event-action-report-partner-event')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('safety-report-reason-inappropriate')),
    );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('safety-report-submit')));
    await tester.tap(find.byKey(const Key('safety-report-submit')));
    await tester.pumpAndSettle();

    expect(
      safetyRepository.requests.single.target,
      const SafetyReportTarget(
        type: SafetyReportTargetType.calendarEvent,
        id: 'partner-event',
      ),
    );
  });

  testWidgets('does not report a current-user-updated calendar event', (
    tester,
  ) async {
    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(),
      initialDate: DateTime(2026, 5, 5),
      calendarEvents: [
        calendarEvent(
          id: 'my-event',
          title: 'My event',
          date: DateTime(2026, 5, 5),
        ),
      ],
    );

    final myEventMenu = find.byKey(const Key('calendar-event-menu-my-event'));
    await tester.ensureVisible(myEventMenu);
    await tester.pumpAndSettle();
    await tester.tap(myEventMenu);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('calendar-event-action-report-my-event')),
      findsNothing,
    );
  });

  testWidgets('keeps styled detail within a narrow enlarged-text viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCalendar(
      tester,
      repository: FakeStoryLoopReadRepository(
        details: {DateTime(2026, 5, 5): completedDetail},
      ),
      initialDate: DateTime(2026, 5, 5),
      textScaleFactor: 1.3,
    );

    final detailContent = find.byKey(
      const Key('calendar-story-detail-content'),
    );
    final scrollView = find.byKey(const Key('calendar-scroll-view'));
    final storySection = find.byKey(const Key('calendar-story-section'));

    expect(tester.getSize(detailContent).width, 320);
    expect(tester.getSize(storySection).width, 320);
    expect(
      tester.getRect(storySection).right,
      lessThanOrEqualTo(tester.getRect(scrollView).right - 20),
    );
    expect(
      find.byKey(const Key('question-answer-grouped-surface')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows card only detail when question has not been generated', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 5): cardOnlyDetail},
    );

    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 5),
    ]);
    final cardStack = find.byType(CalendarStoryCardStack);
    final card = find.byKey(const ValueKey('calendar-story-card-card-1'));
    final detailContent = find.byKey(
      const Key('calendar-story-detail-content'),
    );
    expect(cardStack, findsOneWidget);
    expect(
      tester.getSize(card).width,
      closeTo((tester.getSize(detailContent).width - 16) / 2, 0.5),
    );
    expect(
      tester.getCenter(card).dx,
      closeTo(tester.getCenter(detailContent).dx, 0.5),
    );
    expect(find.text('이 날은 카드만 남겼어요'), findsOneWidget);
    expect(find.text('질문과 별개로 남긴 카드 기록이에요'), findsOneWidget);
    expect(find.text('history question'), findsNothing);
    expect(find.text('09:00'), findsNothing);
  });

  testWidgets('legacy preparing status does not couple cards to questions', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository(
      details: {
        DateTime(2026, 5, 5): twoCardDetail(StoryLoopStatus.questionPreparing),
      },
    );

    await pumpCalendar(tester, repository: repository);
    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();

    expect(find.text('이 날은 카드만 남겼어요'), findsOneWidget);
    expect(find.text('질문과 별개로 남긴 카드 기록이에요'), findsOneWidget);
    expect(find.text('둘에게 어울릴 질문을 고르고 있어요'), findsNothing);
  });

  testWidgets('does not promise a question for a card-only date', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository(
      details: {
        DateTime(2026, 5, 5): twoCardDetail(StoryLoopStatus.cardOnlyCompleted),
      },
    );

    await pumpCalendar(tester, repository: repository);
    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();

    expect(find.text('이 날은 카드만 남겼어요'), findsOneWidget);
    expect(find.text('질문과 별개로 남긴 카드 기록이에요'), findsOneWidget);
    expect(find.text('질문이 준비되면 이 자리에서 함께 볼 수 있어요'), findsNothing);
  });

  testWidgets('shows empty state when selected date has no loop', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository();
    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 5),
    ]);
    expect(find.text('이 날의 질문 기록이 없어요'), findsOneWidget);
    expect(find.text('그 날의 표현 횟수'), findsNothing);
  });

  testWidgets('retries selected past date after detail load failure', (
    tester,
  ) async {
    final repository = FlakyStoryLoopReadRepository(entry: completedDetail);

    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 5),
    ]);
    expect(find.text('기록을 불러오지 못했어요'), findsOneWidget);

    await scrollCalendarUp(tester);
    await tester.tap(find.byKey(const Key('calendar-story-detail-retry')));
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [
      DateTime(2026, 5, 10),
      DateTime(2026, 5, 5),
      DateTime(2026, 5, 5),
    ]);
    expect(find.text('history question'), findsOneWidget);
  });

  testWidgets('uses history hidden copy when my answer is missing', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 5): partnerOnlyDetail},
    );

    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.text('5').first);
    await tester.pumpAndSettle();

    expect(find.text('내 답변이 없어 상대방 답변을 확인할 수 없어요'), findsOneWidget);
    expect(find.text('partner answer'), findsNothing);
    expect(find.text('AI 한 줄 평'), findsNothing);
    expect(find.text('아직 AI 한 줄 평이 없어요'), findsNothing);
  });

  testWidgets('selects today without leaving calendar', (tester) async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 10): todayPendingDetail},
    );

    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();

    expect(repository.requestedDetailDates, [DateTime(2026, 5, 10)]);
    expect(find.text('calendar question route'), findsNothing);
    expect(find.text('today history question'), findsOneWidget);
  });

  testWidgets('opens edit flow for today when my answer is missing', (
    tester,
  ) async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 5, 10): todayPendingDetail},
    );

    await pumpCalendar(tester, repository: repository);

    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('내 답변'));
    await scrollCalendarUp(tester);
    await tester.tap(find.text('내 답변'));
    await tester.pumpAndSettle();

    expect(find.text('calendar question edit route'), findsOneWidget);
  });
}

StoryCardStackItem _stackItem(
  StoryLoopCardDetail card, {
  required int position,
}) {
  return StoryCardStackItem(
    position: position,
    card: card,
    isFeatured: false,
    canDelete: true,
    canFeature: true,
    isRead: true,
  );
}
