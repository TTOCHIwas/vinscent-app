// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/core/presentation/widgets/app_answer_input.dart';
import 'package:vinscent/core/presentation/widgets/character_speech_row.dart';
import 'package:vinscent/features/profile/application/profile_controller.dart';
import 'package:vinscent/features/questions/application/question_detail_provider.dart';
import 'package:vinscent/features/questions/data/question_detail_state.dart';
import 'package:vinscent/features/questions/data/daily_question.dart';
import 'package:vinscent/features/questions/presentation/today_question_answer_screen.dart';
import 'package:vinscent/features/story_loops/application/story_loop_detail_provider.dart';
import 'package:vinscent/features/story_loops/data/story_loop_detail_state.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';

import '../../../support/story_loop_fixtures.dart';

void main() {
  testWidgets(
    'landscape keyboard preserves focus, selection and draft through compact fallback',
    (tester) async {
      await _pump(tester, const Size(740, 400));
      final input = find.byType(EditableText);
      await tester.tap(input);
      await tester.enterText(input, '가로 창에서 작성 중인 답변');
      final before = tester.state<EditableTextState>(find.byType(EditableText));
      final focus = tester.widget<EditableText>(input).focusNode;
      expect(focus.hasFocus, isTrue);
      tester.view.viewInsets = const FakeViewPadding(bottom: 230);
      await tester.pumpAndSettle();
      expect(
        tester.state<EditableTextState>(find.byType(EditableText)),
        same(before),
      );
      expect(focus.hasFocus, isTrue);
      expect(
        tester.widget<EditableText>(input).controller.text,
        '가로 창에서 작성 중인 답변',
      );
      expect(
        tester.getSize(find.byType(AppAnswerInput)).height,
        greaterThan(80),
      );
      expect(tester.takeException(), isNull);
      tester.view.viewInsets = FakeViewPadding.zero;
      tester.view.physicalSize = const Size(400, 740);
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(input).controller.text,
        '가로 창에서 작성 중인 답변',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'long large-text question scrolls without taking the answer space',
    (tester) async {
      await _pump(
        tester,
        const Size(600, 840),
        keyboard: 400,
        textScale: 2,
        longQuestion: true,
      );
      expect(
        tester.getSize(find.byType(AppAnswerInput)).height,
        greaterThanOrEqualTo(100),
      );
      expect(tester.takeException(), isNull);
    },
  );
  for (final size in [
    const Size(390, 844),
    const Size(600, 840),
    const Size(790, 1240),
    const Size(1024, 1366),
    const Size(1240, 790),
  ]) {
    testWidgets('question components fit the portrait policy at $size', (
      tester,
    ) async {
      await _pump(tester, size);
      final tablet = size.width >= 600 && size.height > size.width;
      final card = tester.widget<StoryCardPreviewSurface>(
        find.byType(StoryCardPreviewSurface).first,
      );
      final speech = find
          .descendant(
            of: find.byType(CharacterSpeechRow),
            matching: find.byType(ConstrainedBox),
          )
          .first;
      final landscape = size.width > size.height;
      expect(card.width, tablet || landscape ? greaterThan(172) : 172);
      expect(
        tester.getSize(speech).width,
        tablet || landscape ? greaterThan(360) : 360,
      );
      expect(
        tester.getSize(find.byType(AppAnswerInput)).height,
        greaterThan(100),
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(600, 840), const Size(790, 1240)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'tablet answer stays usable with a keyboard at $size scale $scale',
        (tester) async {
          await _pump(tester, size, keyboard: 400, textScale: scale);
          expect(
            tester.getSize(find.byType(AppAnswerInput)).height,
            greaterThan(80),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  double keyboard = 0,
  double textScale = 1,
  bool longQuestion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            const Scaffold(body: TodayQuestionAnswerEditScreen()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileControllerProvider.overrideWithBuild(
          (ref, notifier) async => null,
        ),
        questionDetailProvider(null).overrideWith(
          (ref) async => LoadedQuestionDetailState(
            question: longQuestion
                ? DailyQuestion(
                    dailyQuestionId: 'daily-question-id',
                    coupleId: 'couple-id',
                    questionId: 'question-id',
                    questionText: List.filled(
                      8,
                      '서로에게 가장 편안하게 마음을 보여줄 수 있었던 순간은 언제였는지 천천히 떠올려볼까?',
                    ).join(' '),
                    questionSource: QuestionSource.curated,
                    questionCategory: 'daily',
                    questionMood: 'warm',
                    assignedDate: DateTime(2026, 7, 6),
                    status: DailyQuestionStatus.pending,
                  )
                : sampleDailyQuestion(),
            answerState: null,
            canEdit: true,
          ),
        ),
        storyLoopDetailProvider(null).overrideWith(
          (ref) async => LoadedStoryLoopDetailState(
            targetDate: DateTime(2026, 7, 6),
            detail: sampleStoryLoopDetail(),
          ),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
