import 'dart:async';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_keyboard_accessory.dart';
import 'package:vinscent/core/presentation/widgets/app_answer_input.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/features/ai/application/ai_focused_question_controller.dart';
import 'package:vinscent/features/ai/data/ai_focused_question_flow.dart';
import 'package:vinscent/features/ai/data/ai_focused_question_history_entry.dart';
import 'package:vinscent/features/ai/presentation/ai_focused_question_screen.dart';
import 'package:vinscent/features/settings/presentation/widgets/settings_page_header.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';

void main() {
  testWidgets(
    'compact keyboard retains a visible answer viewport in the actual shell',
    (tester) async {
      tester.view.physicalSize = const Size(740, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetViewInsets);
      await _pump(tester, _flow(), shell: true);
      final input = find.byType(EditableText);
      await tester.enterText(input, '키보드 입력 확인');
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      await tester.pumpAndSettle();
      await tester.ensureVisible(input);
      await tester.pumpAndSettle();
      final viewport = find
          .ancestor(of: input, matching: find.byType(SingleChildScrollView))
          .first;
      expect(tester.getSize(viewport).height, greaterThan(0));
      final editable = tester.state<EditableTextState>(input);
      final render = editable.renderEditable;
      final caret = render
          .getLocalRectForCaret(
            TextPosition(
              offset: editable.textEditingValue.selection.extentOffset,
            ),
          )
          .shift(render.localToGlobal(Offset.zero));
      expect(tester.getRect(viewport).overlaps(caret), isTrue);
      expect(
        tester
            .hitTestOnBinding(caret.center)
            .path
            .any((entry) => entry.target is RenderEditable),
        isTrue,
      );
      expect(tester.testTextInput.hasAnyClients, isTrue);
      tester.testTextInput.enterText('계속 입력할 수 있어');
      await tester.pump();
      expect(find.text('계속 입력할 수 있어'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  setUp(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!;
    view.physicalSize = const Size(400, 800);
    view.devicePixelRatio = 1;
  });
  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets(
    'landscape puts the answer below its question and history at right',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pump(tester, _flow(), history: const [_historyEntry]);
      final question = tester.getRect(
        find.byKey(const Key('ai-focused-question-text')),
      );
      final answer = tester.getRect(
        find.byKey(const Key('ai-focused-answer-input')),
      );
      final history = tester.getRect(
        find.byKey(const Key('ai-focused-history')),
      );
      expect(answer.left, question.left);
      expect(answer.top, greaterThan(question.bottom));
      expect(answer.width, question.width);
      expect(history.left, greaterThan(answer.right));
      expect(
        tester.widget<AppAnswerInput>(find.byType(AppAnswerInput)).presentation,
        AppAnswerInputPresentation.document,
      );
      await tester.tap(
        find.byKey(const Key('ai-focused-history-question-history-id')),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const Key('ai-focused-question-text'))),
        question,
      );
      expect(find.bySemanticsLabel('함께 보내는 시간이야'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'draft selection and focus survive keyboard, fallback and rotation',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      addTearDown(tester.view.resetViewInsets);
      await _pump(tester, _flow(), history: const [_historyEntry]);
      final input = find.byType(EditableText);
      await tester.tap(input);
      await tester.enterText(input, '함께 산책하고 싶어');
      final original = tester.widget<EditableText>(input);
      final originalState = tester.state<EditableTextState>(input);
      original.controller.selection = const TextSelection(
        baseOffset: 2,
        extentOffset: 5,
      );
      for (final step in [
        (const Size(1240, 790), 320.0),
        (const Size(740, 400), 240.0),
        (const Size(790, 1240), 400.0),
        (const Size(1240, 790), 0.0),
      ]) {
        tester.view.physicalSize = step.$1;
        tester.view.viewInsets = FakeViewPadding(bottom: step.$2);
        await tester.pumpAndSettle();
        final field = tester.widget<EditableText>(input);
        expect(field.controller, same(original.controller));
        expect(field.focusNode, same(original.focusNode));
        expect(field.focusNode.hasFocus, isTrue);
        expect(tester.state<EditableTextState>(input), same(originalState));
        expect(tester.testTextInput.hasAnyClients, isTrue);
        expect(field.controller.text, '함께 산책하고 싶어');
        expect(
          field.controller.selection,
          const TextSelection(baseOffset: 2, extentOffset: 5),
        );
        tester.testTextInput.enterText('키보드 연결 확인');
        await tester.pump();
        expect(field.controller.text, '키보드 연결 확인');
        tester.testTextInput.enterText('함께 산책하고 싶어');
        field.controller.selection = const TextSelection(
          baseOffset: 2,
          extentOffset: 5,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  for (final status in [
    AiFocusedQuestionStatus.waitingPartner,
    AiFocusedQuestionStatus.completed,
  ]) {
    testWidgets('$status retains the independent right history', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pump(
        tester,
        AiFocusedQuestionFlow(status: status, progress: _flow().progress),
        history: const [_historyEntry],
      );
      expect(find.byType(AppAnswerInput), findsNothing);
      final progress = tester.getRect(
        find.byKey(const Key('ai-focused-my-progress')),
      );
      final history = tester.getRect(
        find.byKey(const Key('ai-focused-history')),
      );
      expect(history.left, greaterThan(progress.right));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'right history keeps its heading while loading, empty or failed',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      final pending = Completer<List<AiFocusedQuestionHistoryEntry>>();
      await _pump(
        tester,
        _flow(),
        historyFuture: pending.future,
        settle: false,
      );
      expect(find.text('함께 답한 기록'), findsOneWidget);
      expect(
        find.byKey(const Key('ai-focused-history-loading')),
        findsOneWidget,
      );
      pending.completeError(StateError('history unavailable'));
      await tester.pumpAndSettle();
      expect(find.text('함께 답한 기록'), findsOneWidget);
      expect(find.text('기록을 불러오지 못했어'), findsOneWidget);
      expect(find.byTooltip('기록 다시 불러오기'), findsOneWidget);
      await _pump(tester, _flow());
      expect(find.text('함께 답한 기록'), findsOneWidget);
      expect(find.text('함께 답을 마치면 여기에 쌓여'), findsOneWidget);
    },
  );

  testWidgets('history retry reloads without clearing the current answer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1240, 790);
    var attempts = 0;
    await _pump(
      tester,
      _flow(),
      loadHistory: () async {
        if (++attempts == 1) throw StateError('temporary history failure');
        return [_historyEntry];
      },
    );
    await tester.enterText(find.byType(EditableText), '입력 중인 답변');
    await tester.tap(find.byTooltip('기록 다시 불러오기'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byKey(const Key('ai-focused-history')), findsOneWidget);
    expect(find.text('입력 중인 답변'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fold hinge and large text retain question before the answer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1240, 790);
    const hinge = Rect.fromLTWH(600, 0, 24, 790);
    await _pump(
      tester,
      _flow(),
      history: const [_historyEntry],
      features: const [
        ui.DisplayFeature(
          bounds: hinge,
          type: ui.DisplayFeatureType.hinge,
          state: ui.DisplayFeatureState.postureHalfOpened,
        ),
      ],
    );
    final answer = tester.getRect(
      find.byKey(const Key('ai-focused-answer-input')),
    );
    final history = tester.getRect(find.byKey(const Key('ai-focused-history')));
    expect(answer.overlaps(hinge), isFalse);
    expect(history.overlaps(hinge), isFalse);
    await _pump(tester, _flow(), textScaleFactor: 2);
    expect(find.byKey(const Key('ai-focused-answer-input')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tablet portrait keeps a useful focused answer area with the keyboard',
    (tester) async {
      tester.view.physicalSize = const Size(790, 1240);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 400);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await _pump(tester, _flow());
      expect(
        tester.getSize(find.byKey(const Key('ai-focused-answer-input'))).height,
        inInclusiveRange(180, 360),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows one question and separate progress values', (
    tester,
  ) async {
    await _pump(tester, _flow());

    expect(find.byKey(const Key('ai-focused-question-text')), findsOneWidget);
    expect(find.byKey(const Key('ai-focused-my-progress')), findsOneWidget);
    expect(find.byKey(const Key('ai-focused-couple-progress')), findsOneWidget);
    expect(find.byKey(const Key('ai-focused-answer-input')), findsOneWidget);
    expect(find.byKey(const Key('ai-focused-submit')), findsNothing);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .color,
      AppColors.selection,
    );
  });

  testWidgets('wraps a long question at a large system text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _flow(questionText: '서로에게 가장 편안하게 마음을 보여줄 수 있었던 순간은 언제였는지 천천히 떠올려볼까?'),
      textScaleFactor: 2,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the character count above the keyboard', (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await _pump(tester, _flow());

    final input = find.byKey(const Key('ai-focused-answer-input'));
    await tester.tap(input);
    await tester.pump();

    final characterCount = find.byKey(const Key('ai-focused-character-count'));
    final answerField = find.descendant(
      of: input,
      matching: find.byType(CupertinoTextField),
    );
    final characterCountText = find.descendant(
      of: characterCount,
      matching: find.byType(Text),
    );
    final submitText = find.text('다음');
    expect(characterCount, findsOneWidget);
    expect(find.byKey(const Key('ai-focused-submit')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppKeyboardAccessoryBar),
        matching: characterCount,
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(AppKeyboardAccessoryBar),
        matching: find.byKey(const Key('ai-focused-submit')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(SettingsPageHeader),
        matching: find.byKey(const Key('ai-focused-submit')),
      ),
      findsNothing,
    );
    final characterCountRect = tester.getRect(characterCount);
    expect(characterCountRect.bottom, lessThanOrEqualTo(400));
    expect(
      tester.getRect(characterCountText).left,
      closeTo(tester.getRect(answerField).left, 0.5),
    );
    expect(
      tester.getRect(submitText).right,
      closeTo(tester.getRect(answerField).right, 0.5),
    );
  });

  testWidgets('keeps input focus when the keyboard inset changes', (
    tester,
  ) async {
    addTearDown(tester.view.resetViewInsets);
    await _pump(tester, _flow());

    final input = find.descendant(
      of: find.byKey(const Key('ai-focused-answer-input')),
      matching: find.byType(CupertinoTextField),
    );
    final editableText = find.descendant(
      of: input,
      matching: find.byType(EditableText),
    );
    await tester.tap(input);
    await tester.pump();
    expect(
      tester.widget<EditableText>(editableText).focusNode.hasFocus,
      isTrue,
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    await tester.enterText(input, '집중 질문에 답할게');
    await tester.pump();

    expect(
      find.ancestor(
        of: find.byKey(const Key('ai-focused-character-count')),
        matching: find.byType(AppKeyboardAccessoryBar),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<EditableText>(editableText).focusNode.hasFocus,
      isTrue,
    );
  });

  testWidgets('shows both answers in completed focused history', (
    tester,
  ) async {
    await _pump(tester, _flow(), history: const [_historyEntry]);

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    final historyRow = find.byKey(
      const Key('ai-focused-history-question-history-id'),
    );
    final historyRowRect = tester.getRect(historyRow);
    final historyQuestionRect = tester.getRect(
      find.byKey(const Key('ai-focused-history-question-question-history-id')),
    );
    expect(
      historyQuestionRect.left - historyRowRect.left,
      greaterThanOrEqualTo(16),
    );

    await tester.tap(historyRow);
    await tester.pumpAndSettle();

    expect(find.text('내 답변'), findsOneWidget);
    expect(find.bySemanticsLabel('함께 보내는 시간이야'), findsOneWidget);
    expect(find.text('상대방 답변'), findsOneWidget);
    expect(find.bySemanticsLabel('평온한 일상이야'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  AiFocusedQuestionFlow flow, {
  double textScaleFactor = 1,
  List<AiFocusedQuestionHistoryEntry> history = const [],
  Future<List<AiFocusedQuestionHistoryEntry>>? historyFuture,
  Future<List<AiFocusedQuestionHistoryEntry>> Function()? loadHistory,
  bool settle = true,
  List<ui.DisplayFeature> features = const [],
  bool shell = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        aiFocusedQuestionControllerProvider.overrideWithBuild(
          (ref, notifier) async => flow,
        ),
        aiFocusedQuestionHistoryProvider.overrideWith(
          (ref) =>
              loadHistory?.call() ?? historyFuture ?? Future.value(history),
        ),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScaleFactor),
            displayFeatures: features,
          ),
          child: child!,
        ),
        home: shell
            ? const AppShell(
                location: '/ai/focused',
                child: AiFocusedQuestionScreen(),
              )
            : const Scaffold(body: AiFocusedQuestionScreen()),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const _historyEntry = AiFocusedQuestionHistoryEntry(
  questionId: 'question-history-id',
  questionKey: 'question_history',
  questionText: '서로에게 가장 편안한 순간은 언제야?',
  learningDomain: 'daily_life',
  depth: 'light',
  curriculumPosition: 1,
  myAnswerText: '함께 보내는 시간이야',
  partnerAnswerText: '평온한 일상이야',
);

AiFocusedQuestionFlow _flow({String questionText = '요즘 가장 기대되는 건 뭐야?'}) {
  return AiFocusedQuestionFlow(
    status: AiFocusedQuestionStatus.answering,
    progress: const AiFocusedQuestionProgress(
      curriculumVersion: 1,
      myAnsweredCount: 4,
      partnerAnsweredCount: 3,
      coupleCompletedCount: 3,
      totalCount: 24,
    ),
    question: AiFocusedQuestion(
      id: 'question-id',
      key: 'question-key',
      text: questionText,
      learningDomain: 'daily_life',
      depth: 'exploratory',
      curriculumPosition: 5,
      partnerAnswered: false,
    ),
  );
}
