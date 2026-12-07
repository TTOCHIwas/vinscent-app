// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/core/date/today_controller.dart';
import 'package:vinscent/core/presentation/widgets/character_placeholder.dart';
import 'package:vinscent/core/presentation/widgets/character_speech_message.dart';
import 'package:vinscent/features/ai/application/ai_question_feedback_provider.dart';
import 'package:vinscent/features/ai/data/ai_learning_dashboard.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/couple/data/couple.dart';
import 'package:vinscent/features/profile/application/profile_controller.dart';
import 'package:vinscent/features/profile/data/user_profile.dart';
import 'package:vinscent/features/questions/data/daily_question.dart';
import 'package:vinscent/features/questions/data/daily_question_answer_repository.dart';
import 'package:vinscent/features/questions/data/daily_question_answer_state.dart';
import 'package:vinscent/features/questions/data/daily_question_detail_snapshot.dart';
import 'package:vinscent/features/questions/data/daily_question_read_repository.dart';
import 'package:vinscent/features/questions/presentation/question_route_context.dart';
import 'package:vinscent/features/questions/presentation/today_question_answer_screen.dart';
import 'package:vinscent/features/safety/data/safety_report.dart';
import 'package:vinscent/features/safety/data/safety_report_repository.dart';
import 'package:vinscent/features/story_loops/application/today_story_card_stacks_provider.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_item.dart';
import 'package:vinscent/features/story_loops/data/story_loop_card_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_month_summary_day.dart';
import 'package:vinscent/features/story_loops/data/story_loop_question_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_read_repository.dart';
import 'package:vinscent/features/story_loops/data/today_story_loop_summary.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_pair_layout.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';

import '../../../support/couple_fixtures.dart';
import '../../../support/story_loop_fixtures.dart';
import '../../../support/text_finders.dart';

const _storyDetailOverlayKey = Key('story-card-stack-overlay');
const _storyDetailCloseButtonKey = Key('story-card-stack-close');

Key _storyDetailCardKey(String cardId) => Key('story-card-stack-$cardId');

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

  group('TodayQuestionAnswerScreen', () {
    testWidgets('shows readonly empty answer state', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(tester, repository: repository);

      expect(find.text('05월 31일'), findsOneWidget);
      expect(find.byKey(const Key('question-answer-prompt')), findsOneWidget);
      expect(find.text('today question'), findsOneWidget);
      expect(find.byType(CharacterPlaceholder), findsOneWidget);
      expect(find.text('답변하기'), findsNothing);
      expect(find.text('내 답변'), findsOneWidget);
      expect(find.text('이곳을 눌러서 답변을 입력해주세요'), findsOneWidget);
      expect(find.text('상대방 답변'), findsOneWidget);
      expect(find.text('내 답변을 저장하면 상대방 답변을 확인할 수 있어요'), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsNothing);
      expect(find.text('저장'), findsNothing);
    });

    testWidgets(
      'shows cards above the completed question title in a scrollable detail layout',
      (tester) async {
        final repository = _FakeDailyQuestionAnswerRepository(
          _completedAnswerState,
        );
        final targetDate = DateTime(2026, 5, 31);

        await _pumpRouter(
          tester,
          repository: repository,
          storyLoopDetails: {
            targetDate: _storyLoopDetailFor(
              date: targetDate,
              question: _dailyQuestion,
              answerState: _completedAnswerState,
              canAnswerQuestion: true,
              cards: [
                sampleDetailCard(
                  id: 'partner-detail-card',
                  authorUserId: 'partner-id',
                  submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
                ),
                sampleDetailCard(
                  id: 'my-detail-card',
                  authorUserId: _profile.id,
                  submittedAt: DateTime.parse('2026-05-31T09:10:00Z'),
                ),
              ],
            ),
          },
        );

        final myCard = find.byKey(
          const ValueKey('question-answer-card-my-detail-card'),
        );
        final partnerCard = find.byKey(
          const ValueKey('question-answer-card-partner-detail-card'),
        );
        final questionTitle = find.byKey(const Key('question-detail-title'));
        final scrollView = find.byType(SingleChildScrollView);

        expect(find.byType(StoryCardPreviewSurface), findsNWidgets(2));
        expect(
          tester.getSize(myCard).width,
          StoryCardPairLayout.maximumCardWidth,
        );
        expect(
          tester.getSize(myCard).height,
          StoryCardPairLayout.maximumCardHeight,
        );
        expect(
          tester.getCenter(myCard).dx,
          lessThan(tester.getCenter(partnerCard).dx),
        );
        expect(
          tester.getBottomLeft(myCard).dy,
          lessThan(tester.getTopLeft(questionTitle).dy),
        );
        expect(scrollView, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('shows readonly submitted answer state', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _submittedAnswerState,
      );

      await _pumpRouter(tester, repository: repository);

      expect(find.text('수정'), findsNothing);
      expect(find.text('hello'), findsOneWidget);
      expect(find.text('상대방은 아직 답변하지 않았어요'), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsNothing);
      expect(find.text('저장'), findsNothing);
    });

    testWidgets('reports a revealed partner answer', (tester) async {
      final safetyRepository = _FakeSafetyReportRepository();

      await _pumpRouter(
        tester,
        repository: _FakeDailyQuestionAnswerRepository(_completedAnswerState),
        safetyReportRepository: safetyRepository,
      );

      await tester.tap(find.byKey(const Key('partner-answer-report')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('safety-report-reason-inappropriate')),
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('safety-report-submit')));
      await tester.tap(find.byKey(const Key('safety-report-submit')));
      await tester.pumpAndSettle();

      expect(safetyRepository.requests, hasLength(1));
      expect(
        safetyRepository.requests.single.target,
        const SafetyReportTarget(
          type: SafetyReportTargetType.questionAnswer,
          id: 'partner-answer-id',
        ),
      );
    });

    testWidgets('opens both cards in the shared detail overlay', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );
      final targetDate = DateTime(2026, 5, 31);

      await _pumpRouter(
        tester,
        repository: repository,
        storyLoopDetails: {
          targetDate: _storyLoopDetailFor(
            date: targetDate,
            question: _dailyQuestion,
            answerState: _completedAnswerState,
            canAnswerQuestion: true,
            cards: [
              sampleDetailCard(
                id: 'partner-detail-card',
                authorUserId: 'partner-id',
              ),
              sampleDetailCard(id: 'my-detail-card', authorUserId: _profile.id),
            ],
          ),
        },
      );

      for (final cardId in ['my-detail-card', 'partner-detail-card']) {
        await tester.tap(find.byKey(ValueKey('question-answer-card-$cardId')));
        await tester.pumpAndSettle();

        expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);
        expect(find.byKey(_storyDetailCardKey(cardId)), findsOneWidget);

        await tester.tap(find.byKey(_storyDetailCloseButtonKey));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('hides partner answer before my answer is saved', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _partnerOnlyAnswerState,
      );

      await _pumpRouter(tester, repository: repository);

      expect(find.text('답변하기'), findsNothing);
      expect(find.text('내 답변을 저장하면 상대방 답변을 확인할 수 있어요'), findsOneWidget);
      expect(find.text('partner answer'), findsNothing);
      expect(find.byType(CupertinoTextField), findsNothing);
      expect(find.byKey(const Key('partner-answer-report')), findsNothing);
    });

    testWidgets('shows both answers when completed', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );

      final router = await _pumpRouter(tester, repository: repository);

      expect(find.text('수정'), findsNothing);
      expect(find.text('내 답변'), findsOneWidget);
      expect(find.text('상대방 답변'), findsOneWidget);
      expect(find.text('hello'), findsOneWidget);
      expect(find.text('partner answer'), findsOneWidget);
      expect(find.byKey(const Key('question-detail-title')), findsOneWidget);
      expect(find.byKey(const Key('question-answer-prompt')), findsNothing);
      expect(find.byType(CupertinoTextField), findsNothing);

      await tester.tap(find.text('내 답변'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/home/question');
      expect(find.byType(CupertinoTextField), findsNothing);
    });

    testWidgets('reports an AI-generated question title', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );
      final safetyRepository = _FakeSafetyReportRepository();
      final aiQuestion = DailyQuestion(
        dailyQuestionId: 'ai-daily-question-id',
        coupleId: 'couple-id',
        questionId: 'ai-question-id',
        questionText: 'AI가 만든 오늘 질문',
        questionSource: QuestionSource.ai,
        questionCategory: 'daily',
        questionMood: 'warm',
        assignedDate: DateTime(2026, 5, 31),
        status: DailyQuestionStatus.completed,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        safetyReportRepository: safetyRepository,
        storyLoopDetails: {
          DateTime(2026, 5, 31): _storyLoopDetailFor(
            date: DateTime(2026, 5, 31),
            question: aiQuestion,
            answerState: _completedAnswerState,
            canAnswerQuestion: false,
          ),
        },
      );

      final indicator = find.byKey(const Key('ai-generated-content-indicator'));
      await tester.ensureVisible(indicator);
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

    testWidgets('reports an AI-generated question prompt before answering', (
      tester,
    ) async {
      final safetyRepository = _FakeSafetyReportRepository();
      final targetDate = DateTime(2026, 5, 31);

      await _pumpRouter(
        tester,
        repository: _FakeDailyQuestionAnswerRepository(_emptyAnswerState),
        safetyReportRepository: safetyRepository,
        storyLoopDetails: {
          targetDate: _storyLoopDetailFor(
            date: targetDate,
            question: _aiDailyQuestion,
            answerState: _emptyAnswerState,
            canAnswerQuestion: true,
          ),
        },
      );

      expect(find.byKey(const Key('question-answer-prompt')), findsOneWidget);
      await _submitUnsafeAiReport(tester);

      expect(
        safetyRepository.requests.single.target,
        const SafetyReportTarget(
          type: SafetyReportTargetType.aiQuestion,
          id: 'ai-daily-question-id',
        ),
      );
    });

    testWidgets('shows published AI feedback after both answers', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        aiFeedbacks: {
          'daily-question-id': AiQuestionFeedback(
            dailyQuestionId: 'daily-question-id',
            feedbackText: '서로 다른 방식으로 배려하는 모습이 닮아 있어요.',
            publishedAt: DateTime.utc(2026, 5, 31, 12),
          ),
        },
      );

      expect(find.byKey(const Key('ai-question-feedback')), findsOneWidget);
      expect(find.text('AI의 한마디'), findsNothing);
      expect(
        find.byKey(const Key('ai-question-feedback-character')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ai-question-feedback-prompt')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ai-generated-content-indicator')),
        findsOneWidget,
      );
      expect(
        findTextIgnoringWordJoiners('서로 다른 방식으로 배려하는 모습이 닮아 있어요.'),
        findsOneWidget,
      );
    });

    testWidgets('opens the report flow from published AI feedback', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );
      final safetyRepository = _FakeSafetyReportRepository();

      await _pumpRouter(
        tester,
        repository: repository,
        safetyReportRepository: safetyRepository,
        aiFeedbacks: {
          'daily-question-id': AiQuestionFeedback(
            dailyQuestionId: 'daily-question-id',
            feedbackText: '서로 다른 방식으로 배려하는 모습이 닮아 있어요.',
            publishedAt: DateTime.utc(2026, 5, 31, 12),
          ),
        },
      );

      final indicator = find.byKey(const Key('ai-generated-content-indicator'));
      await tester.ensureVisible(indicator);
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
          type: SafetyReportTargetType.aiFeedback,
          id: 'daily-question-id',
        ),
      );
    });

    testWidgets('shows a character status while feedback is processing', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        processingAiFeedbackIds: {'daily-question-id'},
        settle: false,
      );

      expect(
        find.byKey(const Key('ai-question-feedback-status')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ai-question-feedback-thinking-dots')),
        findsOneWidget,
      );
      expect(
        findTextIgnoringWordJoiners('둘이 남긴 답을 읽고 있어. 잠깐만 기다려줘!'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ai-generated-content-indicator')),
        findsNothing,
      );
      expect(find.byKey(const Key('ai-question-feedback')), findsNothing);
    });

    testWidgets('changes the character status when feedback is delayed', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        delayedAiFeedbackIds: {'daily-question-id'},
        settle: false,
      );

      expect(
        findTextIgnoringWordJoiners('조금만 더 기다려줘. 다 읽으면 바로 알려줄게!'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ai-question-feedback-thinking-dots')),
        findsOneWidget,
      );
    });

    testWidgets('shows a settled message when feedback generation fails', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        failedAiFeedbackIds: {'daily-question-id'},
        settle: false,
      );

      expect(
        findTextIgnoringWordJoiners('이번 한마디는 잘 떠오르지 않았어...'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ai-question-feedback-thinking-dots')),
        findsNothing,
      );
    });

    testWidgets(
      'keeps published feedback beside the character across layouts',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final layout in [
          (width: 360.0, textScaleFactor: 2.0),
          (width: 1024.0, textScaleFactor: 0.8),
        ]) {
          tester.view.physicalSize = Size(layout.width, 1400);
          final repository = _FakeDailyQuestionAnswerRepository(
            _completedAnswerState,
          );

          await _pumpRouter(
            tester,
            repository: repository,
            aiFeedbacks: {
              'daily-question-id': AiQuestionFeedback(
                dailyQuestionId: 'daily-question-id',
                feedbackText: 'You both notice the same small moments and remember them in your own ways.',
                publishedAt: DateTime.utc(2026, 5, 31, 12),
              ),
            },
            textScaleFactor: layout.textScaleFactor,
          );

          final feedback = find.byKey(const Key('ai-question-feedback'));
          final character = find.byKey(
            const Key('ai-question-feedback-character'),
          );
          final message = find.descendant(
            of: feedback,
            matching: find.byKey(const Key('ai-question-feedback-prompt')),
          );

          expect(message, findsOneWidget);
          expect(
            tester.widget<CharacterSpeechMessage>(message).speechText,
            contains('same small moments'),
          );
          final characterRect = tester.getRect(character);
          final messageRect = tester.getRect(message);
          final area = tester.getRect(
            find.descendant(
              of: feedback,
              matching: find.byKey(const Key('character-speech-message-area')),
            ),
          );

          expect(characterRect.right, lessThan(messageRect.left));
          expect(
            (characterRect.left + area.right) / 2,
            closeTo(layout.width / 2, 0.5),
            reason:
                'feedback and character should form one centered row at '
                '${layout.width}px and ${layout.textScaleFactor}x text',
          );
          expect(
            area.right - characterRect.left,
            lessThanOrEqualTo(layout.width >= 600 ? 840 : 360),
            reason: 'feedback row should keep a readable maximum width',
          );
        }
      },
    );

    testWidgets('does not show AI feedback before both answers exist', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _submittedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        aiFeedbacks: {
          'daily-question-id': AiQuestionFeedback(
            dailyQuestionId: 'daily-question-id',
            feedbackText: '아직 공개되면 안 되는 피드백',
            publishedAt: DateTime.utc(2026, 5, 31, 12),
          ),
        },
      );

      expect(find.byKey(const Key('ai-question-feedback')), findsNothing);
      expect(find.text('아직 공개되면 안 되는 피드백'), findsNothing);
    });

    testWidgets('opens edit route from answer action', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(tester, repository: repository);

      await tester.tap(find.text('내 답변'));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoTextField), findsOneWidget);
      expect(find.byKey(const Key('answer-save-action')), findsNothing);
      expect(find.text('상대방 답변'), findsNothing);
    });

    testWidgets('opens edit route from edit action', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _submittedAnswerState,
      );

      await _pumpRouter(tester, repository: repository);

      await tester.tap(find.text('내 답변'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField))
            .controller
            ?.text,
        'hello',
      );
      expect(find.byKey(const Key('answer-save-action')), findsNothing);
      expect(find.text('상대방 답변'), findsNothing);
    });

    testWidgets('retries when question load fails', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);
      final storyLoopRepository = _FailingOnceStoryLoopReadRepository(
        FakeStoryLoopReadRepository(
          details: {
            DateTime(2026, 5, 31): _storyLoopDetailFor(
              date: DateTime(2026, 5, 31),
              question: _dailyQuestion,
              answerState: _emptyAnswerState,
              canAnswerQuestion: true,
            ),
          },
        ),
      );

      await _pumpRouter(
        tester,
        repository: repository,
        storyLoopRepository: storyLoopRepository,
      );

      expect(find.text('질문을 불러오지 못했어요'), findsOneWidget);

      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();

      expect(find.text('today question'), findsOneWidget);
      expect(find.text('질문을 불러오지 못했어요'), findsNothing);
    });

    testWidgets('shows dated question as readonly history', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        storyLoopDetails: {
          DateTime(2026, 5, 30): _storyLoopDetailFor(
            date: DateTime(2026, 5, 30),
            question: _historyQuestion,
            answerState: _historyAnswerState,
            canAnswerQuestion: false,
          ),
        },
        initialLocation: '/calendar/question?date=2026-05-30',
      );

      expect(find.text('05월 30일'), findsOneWidget);
      expect(find.text('history question'), findsOneWidget);
      expect(find.text('history answer'), findsOneWidget);
      expect(find.text('partner answer'), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsNothing);

      await tester.tap(find.text('내 답변'));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoTextField), findsNothing);
    });

    testWidgets('shows invalid date state for malformed route date', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/calendar/question?date=not-a-date',
      );

      expect(find.text('날짜를 확인할 수 없어요'), findsOneWidget);
      expect(find.text('달력에서 다시 날짜를 선택해주세요.'), findsOneWidget);
    });

    testWidgets('swipes to previous dated question', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        storyLoopDetails: {
          DateTime(2026, 5, 29): _historyDetailFor(
            date: DateTime(2026, 5, 29),
            questionText: 'previous history question',
          ),
          DateTime(2026, 5, 30): _storyLoopDetailFor(
            date: DateTime(2026, 5, 30),
            question: _historyQuestion,
            answerState: _historyAnswerState,
            canAnswerQuestion: false,
          ),
        },
        initialLocation: '/calendar/question?date=2026-05-30',
      );

      await tester.fling(
        find.byKey(const Key('question-date-swipe-region')),
        const Offset(400, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('05월 29일'), findsOneWidget);
      expect(find.text('previous history question'), findsOneWidget);
    });

    testWidgets('ignores a short fast dated question flick', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        storyLoopDetails: {
          DateTime(2026, 5, 29): _historyDetailFor(
            date: DateTime(2026, 5, 29),
            questionText: 'previous history question',
          ),
          DateTime(2026, 5, 30): _storyLoopDetailFor(
            date: DateTime(2026, 5, 30),
            question: _historyQuestion,
            answerState: _historyAnswerState,
            canAnswerQuestion: false,
          ),
        },
        initialLocation: '/calendar/question?date=2026-05-30',
      );

      await tester.fling(
        find.byKey(const Key('question-date-swipe-region')),
        const Offset(64, 0),
        2000,
      );
      await tester.pumpAndSettle();

      expect(find.text('05월 30일'), findsOneWidget);
      expect(find.text('history question'), findsOneWidget);
    });

    testWidgets('swipes to next date and keeps today editable', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        storyLoopDetails: {
          DateTime(2026, 5, 30): _storyLoopDetailFor(
            date: DateTime(2026, 5, 30),
            question: _historyQuestion,
            answerState: _historyAnswerState,
            canAnswerQuestion: false,
          ),
        },
        initialLocation: '/calendar/question?date=2026-05-30',
      );

      await tester.fling(
        find.byKey(const Key('question-date-swipe-region')),
        const Offset(-400, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('05월 31일'), findsOneWidget);
      expect(find.text('today question'), findsOneWidget);

      await tester.tap(find.text('내 답변'));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoTextField), findsOneWidget);
    });

    testWidgets('does not swipe before relationship start date', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        storyLoopDetails: {
          DateTime(2026, 5, 30): _storyLoopDetailFor(
            date: DateTime(2026, 5, 30),
            question: _historyQuestion,
            answerState: _historyAnswerState,
            canAnswerQuestion: false,
          ),
        },
        initialLocation: '/calendar/question?date=2026-05-30',
        relationshipStartDate: DateTime(2026, 5, 30),
      );

      await tester.fling(
        find.byKey(const Key('question-date-swipe-region')),
        const Offset(400, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('05월 30일'), findsOneWidget);
      expect(find.text('history question'), findsOneWidget);
    });

    testWidgets('does not swipe after today', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question?date=2026-05-31',
      );

      await tester.fling(
        find.byKey(const Key('question-date-swipe-region')),
        const Offset(-400, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('05월 31일'), findsOneWidget);
      expect(find.text('today question'), findsOneWidget);
    });
  });

  group('TodayQuestionAnswerEditScreen', () {
    testWidgets('reports an AI-generated question prompt while answering', (
      tester,
    ) async {
      final safetyRepository = _FakeSafetyReportRepository();
      final targetDate = DateTime(2026, 5, 31);

      await _pumpRouter(
        tester,
        repository: _FakeDailyQuestionAnswerRepository(_emptyAnswerState),
        safetyReportRepository: safetyRepository,
        initialLocation: '/home/question/edit',
        storyLoopDetails: {
          targetDate: _storyLoopDetailFor(
            date: targetDate,
            question: _aiDailyQuestion,
            answerState: _emptyAnswerState,
            canAnswerQuestion: true,
          ),
        },
      );

      expect(find.byKey(const Key('question-answer-prompt')), findsOneWidget);
      await _submitUnsafeAiReport(tester);

      expect(
        safetyRepository.requests.single.target,
        const SafetyReportTarget(
          type: SafetyReportTargetType.aiQuestion,
          id: 'ai-daily-question-id',
        ),
      );
    });

    testWidgets(
      'shows home-sized cards above the horizontal question prompt without page scrolling',
      (tester) async {
        final repository = _FakeDailyQuestionAnswerRepository(
          _emptyAnswerState,
        );
        final targetDate = DateTime(2026, 5, 31);

        await _pumpRouter(
          tester,
          repository: repository,
          initialLocation: '/home/question/edit',
          storyLoopDetails: {
            targetDate: _storyLoopDetailFor(
              date: targetDate,
              question: _dailyQuestion,
              answerState: _emptyAnswerState,
              canAnswerQuestion: true,
              cards: [
                sampleDetailCard(
                  id: 'partner-card',
                  authorUserId: 'partner-id',
                  submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
                ),
                sampleDetailCard(
                  id: 'my-card',
                  authorUserId: _profile.id,
                  submittedAt: DateTime.parse('2026-05-31T09:10:00Z'),
                ),
              ],
            ),
          },
        );

        final myCard = find.byKey(
          const ValueKey('question-answer-card-my-card'),
        );
        final partnerCard = find.byKey(
          const ValueKey('question-answer-card-partner-card'),
        );
        final character = find.byKey(const Key('question-answer-character'));
        final question = find.byKey(const Key('question-answer-prompt'));

        expect(find.byType(StoryCardPreviewSurface), findsNWidgets(2));
        final speechMessage = tester.widget<CharacterSpeechMessage>(question);
        expect(speechMessage.speechText, _dailyQuestion.questionText);
        expect(
          find.descendant(of: question, matching: find.byType(CustomPaint)),
          findsNothing,
        );
        expect(
          tester.getSize(myCard).width,
          StoryCardPairLayout.maximumCardWidth,
        );
        expect(
          tester.getSize(myCard).height,
          StoryCardPairLayout.maximumCardHeight,
        );
        expect(
          tester.getCenter(myCard).dx,
          lessThan(tester.getCenter(partnerCard).dx),
        );
        expect(
          tester.getBottomLeft(myCard).dy,
          lessThan(tester.getTopLeft(character).dy),
        );
        expect(
          tester.getCenter(character).dx,
          lessThan(tester.getCenter(question).dx),
        );
        expect(
          find.descendant(
            of: find.byType(TodayQuestionAnswerEditScreen),
            matching: find.byType(SingleChildScrollView),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('collapses cards while the keyboard is visible', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
      );
      await _openAnswerKeyboard(tester);

      expect(find.byType(StoryCardPreviewSurface), findsNothing);
      expect(
        find.byKey(const Key('question-answer-character')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('question-answer-prompt')), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsOneWidget);
      expect(find.text('저장'), findsNothing);
      final saveBar = find.byKey(const Key('answer-save-bar'));
      final characterCount = find.byKey(const Key('answer-character-count'));
      final saveAction = find.byKey(const Key('answer-save-action'));
      final characterCountText = find.descendant(
        of: characterCount,
        matching: find.text('0 / 500'),
      );
      final saveIcon = find.descendant(
        of: saveAction,
        matching: find.byIcon(Icons.check_rounded),
      );
      final textFieldRect = tester.getRect(find.byType(CupertinoTextField));
      final saveBarRect = tester.getRect(saveBar);
      final screenHeight =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final keyboardHeight = 300 / tester.view.devicePixelRatio;
      expect(saveBar, findsOneWidget);
      expect(
        find.descendant(of: saveBar, matching: characterCount),
        findsOneWidget,
      );
      expect(
        find.descendant(of: saveBar, matching: saveAction),
        findsOneWidget,
      );
      expect(saveBarRect.top, greaterThanOrEqualTo(textFieldRect.bottom));
      expect(saveBarRect.bottom, screenHeight - keyboardHeight);
      expect(
        tester.getRect(characterCountText).left,
        closeTo(textFieldRect.left, 0.5),
      );
      expect(saveIcon, findsOneWidget);
      expect(
        tester.getRect(saveAction).right,
        closeTo(textFieldRect.right, 0.5),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens cards in the shared detail overlay while answering', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);
      final targetDate = DateTime(2026, 5, 31);

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
        storyLoopDetails: {
          targetDate: _storyLoopDetailFor(
            date: targetDate,
            question: _dailyQuestion,
            answerState: _emptyAnswerState,
            canAnswerQuestion: true,
            cards: [
              sampleDetailCard(id: 'partner-card', authorUserId: 'partner-id'),
              sampleDetailCard(id: 'my-card', authorUserId: _profile.id),
            ],
          ),
        },
      );

      await tester.tap(
        find.byKey(const ValueKey('question-answer-card-my-card')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);
      expect(find.byKey(_storyDetailCardKey('my-card')), findsOneWidget);
      expect(find.byType(TodayQuestionAnswerEditScreen), findsOneWidget);
    });

    testWidgets('disables submit for blank answer', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
      );
      await _openAnswerKeyboard(tester);

      expect(find.text('05월 31일'), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsOneWidget);
      expect(find.byType(CharacterPlaceholder), findsOneWidget);
      expect(find.text('답변 입력'), findsOneWidget);
      expect(find.text('0 / 500'), findsOneWidget);
      final input = tester.widget<CupertinoTextField>(
        find.byType(CupertinoTextField),
      );
      expect(input.decoration, isNull);
      expect(input.expands, isTrue);

      await tester.tap(find.byKey(const Key('answer-save-action')));
      await tester.pump();

      expect(repository.submitCallCount, 0);
    });

    testWidgets('submits valid answer and returns to readonly screen', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _emptyAnswerState,
        submittedState: _submittedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
      );
      await _openAnswerKeyboard(tester);

      await tester.enterText(find.byType(CupertinoTextField), 'hello');
      await tester.pump();

      expect(find.text('5 / 500'), findsOneWidget);

      await tester.tap(find.byKey(const Key('answer-save-action')));
      await tester.pumpAndSettle();

      expect(repository.submitCallCount, 1);
      expect(repository.submittedAnswers, ['hello']);
      expect(find.byType(CupertinoTextField), findsNothing);
      expect(find.text('수정'), findsNothing);
      expect(find.text('hello'), findsOneWidget);
      expect(find.text('상대방은 아직 답변하지 않았어요'), findsOneWidget);
    });

    testWidgets('keeps draft and shows inline error when submit fails', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _emptyAnswerState,
        submittedState: _submittedAnswerState,
        submitFailuresBeforeSuccess: 1,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
      );
      await _openAnswerKeyboard(tester);

      await tester.enterText(find.byType(CupertinoTextField), 'hello');
      await tester.pump();

      await tester.tap(find.byKey(const Key('answer-save-action')));
      await tester.pumpAndSettle();

      expect(repository.submitCallCount, 1);
      expect(repository.submittedAnswers, ['hello']);
      expect(
        tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField))
            .controller
            ?.text,
        'hello',
      );
      expect(find.text('답변을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsOneWidget);

      await _openAnswerKeyboard(tester);
      await tester.tap(find.byKey(const Key('answer-save-action')));
      await tester.pumpAndSettle();

      expect(repository.submitCallCount, 2);
      expect(repository.submittedAnswers, ['hello', 'hello']);
      expect(find.text('답변을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.'), findsNothing);
      expect(find.byType(CupertinoTextField), findsNothing);
      expect(find.text('hello'), findsOneWidget);
    });

    testWidgets('disables submit when answer is too long', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
      );
      await _openAnswerKeyboard(tester);

      await tester.enterText(find.byType(CupertinoTextField), 'a' * 501);
      await tester.pump();

      expect(find.text('501 / 500'), findsOneWidget);

      await tester.tap(find.byKey(const Key('answer-save-action')));
      await tester.pump();

      expect(repository.submitCallCount, 0);
    });

    testWidgets('shows existing answer as editable', (tester) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _submittedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
      );
      await _openAnswerKeyboard(tester);

      expect(
        tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField))
            .controller
            ?.text,
        'hello',
      );
      expect(find.text('저장'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('answer-save-action')),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(find.text('상대방 답변'), findsNothing);
    });

    testWidgets('blocks direct edit route after both answers are completed', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(
        _completedAnswerState,
      );

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/home/question/edit',
      );

      expect(find.byType(CupertinoTextField), findsNothing);
      expect(find.byKey(const Key('answer-save-action')), findsNothing);
      expect(find.text('답변을 작성할 수 없어요'), findsOneWidget);
      expect(repository.submitCallCount, 0);
    });

    testWidgets('returns to calendar detail when leaving edit with pop stack', (
      tester,
    ) async {
      final repository = _FakeDailyQuestionAnswerRepository(_emptyAnswerState);

      await _pumpRouter(
        tester,
        repository: repository,
        initialLocation: '/calendar/question?date=2026-05-31',
      );

      await tester.tap(find.text('내 답변'));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoTextField), findsOneWidget);

      await tester.tap(find.byTooltip('뒤로가기'));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoTextField), findsNothing);
      expect(find.text('today question'), findsOneWidget);
    });

    testWidgets(
      'submits from calendar source and restores dated detail route',
      (tester) async {
        final repository = _FakeDailyQuestionAnswerRepository(
          _emptyAnswerState,
          submittedState: _submittedAnswerState,
        );

        await _pumpRouter(
          tester,
          repository: repository,
          initialLocation:
              '/home/question/edit?source=calendar&date=2026-05-31',
        );
        await _openAnswerKeyboard(tester);

        await tester.enterText(find.byType(CupertinoTextField), 'hello');
        await tester.pump();

        await tester.tap(find.byKey(const Key('answer-save-action')));
        await tester.pumpAndSettle();

        expect(find.byType(CupertinoTextField), findsNothing);
        expect(find.text('hello'), findsOneWidget);
        expect(find.text('today question'), findsOneWidget);
      },
    );
  });
}

Future<void> _submitUnsafeAiReport(WidgetTester tester) async {
  final indicator = find.byKey(const Key('ai-generated-content-indicator'));
  await tester.ensureVisible(indicator);
  await tester.tap(indicator);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('ai-generated-content-report')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('safety-report-reason-unsafeAi')));
  await tester.pump();
  await tester.ensureVisible(find.byKey(const Key('safety-report-submit')));
  await tester.tap(find.byKey(const Key('safety-report-submit')));
  await tester.pumpAndSettle();
}

Future<void> _openAnswerKeyboard(WidgetTester tester) async {
  await tester.tap(find.byType(CupertinoTextField));
  tester.view.viewInsets = const FakeViewPadding(bottom: 300);
  await tester.pumpAndSettle();
}

Future<GoRouter> _pumpRouter(
  WidgetTester tester, {
  required _FakeDailyQuestionAnswerRepository repository,
  String initialLocation = '/home/question',
  Map<DateTime, StoryLoopDetail?> storyLoopDetails = const {},
  StoryLoopReadRepository? storyLoopRepository,
  DateTime? relationshipStartDate,
  double viewInsetsBottom = 0,
  Map<String, AiQuestionFeedback> aiFeedbacks = const {},
  Set<String> processingAiFeedbackIds = const {},
  Set<String> delayedAiFeedbackIds = const {},
  Set<String> failedAiFeedbackIds = const {},
  SafetyReportRepository? safetyReportRepository,
  double textScaleFactor = 1,
  bool settle = true,
}) async {
  tester.view.viewInsets = FakeViewPadding(bottom: viewInsetsBottom);
  addTearDown(tester.view.resetViewInsets);

  final today = DateTime(2026, 5, 31);
  final normalizedDetails = <DateTime, StoryLoopDetail?>{
    for (final entry in storyLoopDetails.entries)
      DateTime(entry.key.year, entry.key.month, entry.key.day): entry.value,
  };
  final resolvedStoryLoopRepository =
      storyLoopRepository ??
      _QuestionScreenStoryLoopReadRepository(
        today: today,
        answerRepository: repository,
        details: normalizedDetails,
      );
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/home/question',
        builder: (context, state) {
          final dateQuery = state.uri.queryParameters['date'];
          final targetDate = parseQuestionRouteDate(dateQuery);
          return Scaffold(
            body: TodayQuestionAnswerScreen(
              targetDate: targetDate,
              hasInvalidTargetDate: hasInvalidQuestionRouteDate(dateQuery),
            ),
          );
        },
      ),
      GoRoute(
        path: '/home/question/edit',
        builder: (context, state) => Scaffold(
          body: TodayQuestionAnswerEditScreen(
            routeContext: QuestionRouteContext.fromEditUri(state.uri),
          ),
        ),
      ),
      GoRoute(
        path: '/calendar/question',
        builder: (context, state) {
          final dateQuery = state.uri.queryParameters['date'];
          final targetDate = parseQuestionRouteDate(dateQuery);
          return Scaffold(
            body: TodayQuestionAnswerScreen(
              targetDate: targetDate,
              hasInvalidTargetDate: hasInvalidQuestionRouteDate(dateQuery),
              backLocation: '/calendar',
            ),
          );
        },
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todayControllerProvider.overrideWithBuild(
          (ref, notifier) => DateTime(2026, 5, 31),
        ),
        coupleControllerProvider.overrideWithBuild(
          (ref, notifier) async =>
              _activeCoupleFor(relationshipStartDate: relationshipStartDate),
        ),
        profileControllerProvider.overrideWithBuild(
          (ref, notifier) async => _profile,
        ),
        dailyQuestionAnswerRepositoryProvider.overrideWithValue(repository),
        aiQuestionFeedbackProvider.overrideWith(
          (ref, dailyQuestionId) => Stream.value(
            _aiFeedbackState(
              dailyQuestionId,
              aiFeedbacks: aiFeedbacks,
              processingIds: processingAiFeedbackIds,
              delayedIds: delayedAiFeedbackIds,
              failedIds: failedAiFeedbackIds,
            ),
          ),
        ),
        storyLoopReadRepositoryProvider.overrideWithValue(
          resolvedStoryLoopRepository,
        ),
        storyCardStackProvider.overrideWith((ref, request) async {
          final detail = await resolvedStoryLoopRepository.fetchDetail(
            request.date,
          );
          final cards = [...?detail?.cards]
            ..removeWhere((card) => card.authorUserId != request.authorUserId)
            ..sort(
              (left, right) => left.submittedAt.compareTo(right.submittedAt),
            );
          return [
            for (var index = 0; index < cards.length; index++)
              StoryCardStackItem(
                position: index + 1,
                card: cards[index],
                isFeatured: false,
                canDelete: cards[index].authorUserId == _profile.id,
                canFeature: cards[index].authorUserId == _profile.id,
                isRead: true,
              ),
          ];
        }),
        dailyQuestionReadRepositoryProvider.overrideWithValue(
          _StoryLoopBackedDailyQuestionReadRepository(
            today: today,
            storyLoopRepository: resolvedStoryLoopRepository,
          ),
        ),
        if (safetyReportRepository != null)
          safetyReportRepositoryProvider.overrideWithValue(
            safetyReportRepository,
          ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScaleFactor)),
          child: child!,
        ),
      ),
    ),
  );

  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var pumpCount = 0; pumpCount < 5; pumpCount++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }
  return router;
}

class _StoryLoopBackedDailyQuestionReadRepository
    implements DailyQuestionReadRepository {
  const _StoryLoopBackedDailyQuestionReadRepository({
    required this.today,
    required this.storyLoopRepository,
  });

  final DateTime today;
  final StoryLoopReadRepository storyLoopRepository;

  @override
  Future<DailyQuestionDetailSnapshot?> fetchDetail(DateTime? date) async {
    final targetDate = date ?? today;
    final detail = await storyLoopRepository.fetchDetail(targetDate);
    final question = detail?.question;
    if (detail == null || question == null) {
      return null;
    }

    return DailyQuestionDetailSnapshot(
      coupleId: detail.coupleId,
      coupleDate: detail.coupleDate,
      accessMode: detail.accessMode,
      canAnswerQuestion: detail.canAnswerQuestion,
      question: question.question,
      answerState: question.answerState,
    );
  }
}

AiQuestionFeedbackState _aiFeedbackState(
  String dailyQuestionId, {
  required Map<String, AiQuestionFeedback> aiFeedbacks,
  required Set<String> processingIds,
  required Set<String> delayedIds,
  required Set<String> failedIds,
}) {
  final feedback = aiFeedbacks[dailyQuestionId];
  if (feedback != null) {
    return AiQuestionFeedbackPublished(feedback);
  }

  if (processingIds.contains(dailyQuestionId)) {
    return const AiQuestionFeedbackProcessing();
  }

  if (delayedIds.contains(dailyQuestionId)) {
    return const AiQuestionFeedbackDelayed();
  }

  if (failedIds.contains(dailyQuestionId)) {
    return const AiQuestionFeedbackFailed();
  }

  return const AiQuestionFeedbackDisabled();
}

class _FailingOnceStoryLoopReadRepository implements StoryLoopReadRepository {
  _FailingOnceStoryLoopReadRepository(this.delegate);

  final StoryLoopReadRepository delegate;
  var _hasFailed = false;

  @override
  Future<StoryLoopDetail?> fetchDetail(DateTime date) async {
    if (!_hasFailed) {
      _hasFailed = true;
      throw Exception('detail unavailable');
    }

    return delegate.fetchDetail(date);
  }

  @override
  Future<List<StoryLoopMonthSummaryDay>> fetchMonthSummary(DateTime month) {
    return delegate.fetchMonthSummary(month);
  }

  @override
  Future<TodayStoryLoopSummary?> fetchTodaySummary() {
    return delegate.fetchTodaySummary();
  }
}

class _FakeSafetyReportRepository implements SafetyReportRepository {
  final List<SafetyReportRequest> requests = [];

  @override
  Future<void> submit(SafetyReportRequest request) async {
    requests.add(request);
  }
}

class _QuestionScreenStoryLoopReadRepository
    implements StoryLoopReadRepository {
  const _QuestionScreenStoryLoopReadRepository({
    required this.today,
    required this.answerRepository,
    required this.details,
  });

  final DateTime today;
  final _FakeDailyQuestionAnswerRepository answerRepository;
  final Map<DateTime, StoryLoopDetail?> details;

  @override
  Future<StoryLoopDetail?> fetchDetail(DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    if (details.containsKey(normalizedDate)) {
      return details[normalizedDate];
    }

    if (normalizedDate == today) {
      return _storyLoopDetailFor(
        date: today,
        question: _dailyQuestion,
        answerState: answerRepository.currentState,
        canAnswerQuestion: true,
      );
    }

    return null;
  }

  @override
  Future<List<StoryLoopMonthSummaryDay>> fetchMonthSummary(
    DateTime month,
  ) async {
    return const [];
  }

  @override
  Future<TodayStoryLoopSummary?> fetchTodaySummary() async {
    return null;
  }
}

class _FakeDailyQuestionAnswerRepository
    implements DailyQuestionAnswerRepository {
  _FakeDailyQuestionAnswerRepository(
    this.initialState, {
    DailyQuestionAnswerState? submittedState,
    this.submitFailuresBeforeSuccess = 0,
  }) : submittedState = submittedState ?? initialState,
       currentState = initialState;

  final DailyQuestionAnswerState initialState;
  final DailyQuestionAnswerState submittedState;
  int submitFailuresBeforeSuccess;
  DailyQuestionAnswerState currentState;
  final submittedAnswers = <String>[];
  var submitCallCount = 0;

  @override
  Future<DailyQuestionAnswerState> submitDailyQuestionAnswer({
    required String dailyQuestionId,
    required String answerText,
  }) async {
    submitCallCount += 1;
    submittedAnswers.add(answerText);
    if (submitFailuresBeforeSuccess > 0) {
      submitFailuresBeforeSuccess -= 1;
      throw Exception('submit failed');
    }

    currentState = submittedState;
    return submittedState;
  }
}

final _dailyQuestion = DailyQuestion(
  dailyQuestionId: 'daily-question-id',
  coupleId: 'couple-id',
  questionId: 'question-id',
  questionText: 'today question',
  questionSource: QuestionSource.curated,
  questionCategory: 'daily',
  questionMood: 'warm',
  assignedDate: DateTime(2026, 5, 31),
  status: DailyQuestionStatus.pending,
);

final _aiDailyQuestion = DailyQuestion(
  dailyQuestionId: 'ai-daily-question-id',
  coupleId: 'couple-id',
  questionId: 'ai-question-id',
  questionText: 'AI가 만든 오늘 질문',
  questionSource: QuestionSource.ai,
  questionCategory: 'daily',
  questionMood: 'warm',
  assignedDate: DateTime(2026, 5, 31),
  status: DailyQuestionStatus.pending,
);

final _historyQuestion = DailyQuestion(
  dailyQuestionId: 'history-daily-question-id',
  coupleId: 'couple-id',
  questionId: 'history-question-id',
  questionText: 'history question',
  questionSource: QuestionSource.curated,
  questionCategory: 'daily',
  questionMood: 'warm',
  assignedDate: DateTime(2026, 5, 30),
  status: DailyQuestionStatus.completed,
);

final _historyAnswerState = const DailyQuestionAnswerState(
  dailyQuestionId: 'history-daily-question-id',
  status: DailyQuestionStatus.completed,
  myAnswerId: 'history-answer-id',
  myAnswerText: 'history answer',
  partnerAnswerExists: true,
  partnerAnswerId: 'partner-answer-id',
  partnerAnswerText: 'partner answer',
  answerCount: 2,
);

StoryLoopDetail _storyLoopDetailFor({
  required DateTime date,
  required DailyQuestion question,
  required DailyQuestionAnswerState answerState,
  required bool canAnswerQuestion,
  List<StoryLoopCardDetail>? cards,
}) {
  return sampleStoryLoopDetail(
    coupleDate: date,
    canAnswerQuestion: canAnswerQuestion,
    cards: cards,
    question: StoryLoopQuestionDetail(
      question: question,
      answerState: answerState,
    ),
  );
}

final _profile = UserProfile(
  id: 'user-a',
  displayName: '연인',
  birthDate: DateTime(2000),
  onboardingCompletedAt: DateTime(2026),
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

StoryLoopDetail _historyDetailFor({
  required DateTime date,
  required String questionText,
}) {
  final question = DailyQuestion(
    dailyQuestionId: 'history-${date.day}-daily-question-id',
    coupleId: 'couple-id',
    questionId: 'history-${date.day}-question-id',
    questionText: questionText,
    questionSource: QuestionSource.curated,
    questionCategory: 'daily',
    questionMood: 'warm',
    assignedDate: date,
    status: DailyQuestionStatus.completed,
  );

  final answerState = DailyQuestionAnswerState(
    dailyQuestionId: 'history-${date.day}-daily-question-id',
    status: DailyQuestionStatus.completed,
    myAnswerId: 'history-${date.day}-answer-id',
    myAnswerText: 'history ${date.day} answer',
    partnerAnswerExists: true,
    partnerAnswerId: 'partner-answer-id',
    partnerAnswerText: 'partner answer',
    answerCount: 2,
  );

  return _storyLoopDetailFor(
    date: date,
    question: question,
    answerState: answerState,
    canAnswerQuestion: false,
  );
}

Couple _activeCoupleFor({DateTime? relationshipStartDate}) {
  return activeCouple(
    inviteCode: 'ABC123',
    userAId: 'user-a-id',
    userBId: 'user-b-id',
    relationshipStartDate: relationshipStartDate ?? DateTime(2026, 5, 1),
    currentDate: DateTime(2026, 5, 31),
    connectedAt: DateTime(2026, 5, 1),
    createdAt: DateTime(2026, 5, 1),
    updatedAt: DateTime(2026, 5, 1),
  );
}

const _emptyAnswerState = DailyQuestionAnswerState(
  dailyQuestionId: 'daily-question-id',
  status: DailyQuestionStatus.pending,
  partnerAnswerExists: false,
  answerCount: 0,
);

const _submittedAnswerState = DailyQuestionAnswerState(
  dailyQuestionId: 'daily-question-id',
  status: DailyQuestionStatus.answeredByOne,
  myAnswerId: 'answer-id',
  myAnswerText: 'hello',
  partnerAnswerExists: false,
  answerCount: 1,
);

const _partnerOnlyAnswerState = DailyQuestionAnswerState(
  dailyQuestionId: 'daily-question-id',
  status: DailyQuestionStatus.answeredByOne,
  partnerAnswerExists: true,
  partnerAnswerId: 'partner-answer-id',
  partnerAnswerText: 'partner answer',
  answerCount: 1,
);

const _completedAnswerState = DailyQuestionAnswerState(
  dailyQuestionId: 'daily-question-id',
  status: DailyQuestionStatus.completed,
  myAnswerId: 'answer-id',
  myAnswerText: 'hello',
  partnerAnswerExists: true,
  partnerAnswerId: 'partner-answer-id',
  partnerAnswerText: 'partner answer',
  answerCount: 2,
);
