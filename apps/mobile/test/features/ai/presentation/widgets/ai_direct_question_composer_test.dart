// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/date/today_controller.dart';
import 'package:vinscent/features/ai/application/ai_direct_question_controller.dart';
import 'package:vinscent/core/presentation/widgets/app_keyboard_accessory.dart';
import 'package:vinscent/core/presentation/widgets/app_keyboard_dismiss_scope.dart';
import 'package:vinscent/core/presentation/widgets/word_boundary_text.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/features/ai/data/ai_direct_question_history.dart';
import 'package:vinscent/features/ai/data/ai_direct_question_repository.dart';
import 'package:vinscent/features/ai/presentation/ai_direct_question_composer_controller.dart';
import 'package:vinscent/features/ai/presentation/widgets/ai_direct_question_composer.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/features/characters/presentation/widgets/couple_character_avatar.dart';
import 'package:vinscent/features/safety/data/safety_report.dart';
import 'package:vinscent/features/safety/data/safety_report_repository.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';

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

  testWidgets('landscape input remains usable beside the floating dock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1240, 790);
    await _pump(
      tester,
      _FakeDirectQuestionRepository(history: _history()),
      withShell: true,
    );
    final dock = tester.getRect(find.byType(AppBottomBar));
    final submit = tester.getRect(
      find.byKey(const Key('ai-direct-inline-submit')),
    );
    expect(submit.overlaps(dock), isFalse);
    expect(submit.right, lessThan(dock.left));
    await tester.enterText(find.byType(CupertinoTextField), '오늘의 질문');
    expect(find.text('오늘의 질문'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet portrait widens the answer with the input area', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(790, 1240);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(tester, _FakeDirectQuestionRepository(history: _history()));
    await _ask(tester);
    final character = tester.getRect(
      find.byKey(const Key('ai-direct-answer-character-answer-id')),
    );
    final messageArea = tester.getRect(
      find.byKey(const Key('ai-direct-answer-bubble-answer-id')),
    );
    expect(character.width, 40);
    expect(messageArea.width, greaterThan(600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows only the current exchange when a question exists', (
    tester,
  ) async {
    final repository = _FakeDirectQuestionRepository(history: _history());

    await _pump(tester, repository);
    await _ask(tester);

    expect(
      find.byKey(const Key('ai-direct-question-composer')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ai-direct-guide-character')), findsNothing);
    expect(find.byType(CoupleCharacterAvatar), findsOneWidget);
    expect(
      tester
          .widget<CoupleCharacterAvatar>(
            find.byKey(const Key('ai-direct-answer-character-answer-id')),
          )
          .size,
      40,
    );
    expect(_wordBoundaryText('우리 둘은 쉬는 날에 뭘 하면 잘 맞을까?'), findsOneWidget);
    expect(_wordBoundaryText('가볍게 걸으며 이야기하는 시간이 잘 어울려'), findsOneWidget);
    expect(find.text('최근 답변'), findsNothing);
    expect(
      find.byKey(const Key('ai-generated-content-indicator')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ai-direct-history-open')), findsNothing);
    expect(find.text('빈센트'), findsNothing);
    expect(find.text('기억한 내용 보기'), findsOneWidget);
    expect(
      tester
          .getRect(
            find.byKey(const Key('ai-direct-answer-character-answer-id')),
          )
          .bottom,
      lessThan(
        tester.getRect(_wordBoundaryText('가볍게 걸으며 이야기하는 시간이 잘 어울려')).top,
      ),
    );
  });

  testWidgets('opens the report flow from a generated direct answer', (
    tester,
  ) async {
    final safetyRepository = _FakeSafetyReportRepository();
    await _pump(
      tester,
      _FakeDirectQuestionRepository(history: _history()),
      safetyReportRepository: safetyRepository,
    );

    await _ask(tester);
    await tester.tap(find.byKey(const Key('ai-generated-content-indicator')));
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
        type: SafetyReportTargetType.aiDirectAnswer,
        id: 'answer-id',
      ),
    );
  });

  testWidgets('opens the report flow from a generated follow-up', (
    tester,
  ) async {
    final safetyRepository = _FakeSafetyReportRepository();
    await _pump(
      tester,
      _FakeDirectQuestionRepository(
        history: _history(questions: [_questionWithPendingFollowUp]),
      ),
      safetyReportRepository: safetyRepository,
    );

    await tester.tap(find.byKey(const Key('ai-generated-content-indicator')));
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
        type: SafetyReportTargetType.aiDirectAnswer,
        id: 'completed-question',
      ),
    );
  });

  testWidgets('shows vertically separated follow-up decision actions', (
    tester,
  ) async {
    final repository = _FakeDirectQuestionRepository(
      history: _history(questions: [_questionWithPendingFollowUp]),
    );
    await _pump(tester, repository);

    final approve = find.byKey(
      const Key('ai-direct-follow-up-approve-completed-question'),
    );
    final dismiss = find.byKey(
      const Key('ai-direct-follow-up-dismiss-completed-question'),
    );
    expect(
      tester
          .widget<CoupleCharacterAvatar>(
            find.byKey(
              const Key('ai-direct-answer-character-completed-question'),
            ),
          )
          .size,
      40,
    );
    await tester.ensureVisible(dismiss);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('ai-direct-follow-up-question-completed-question')),
      findsOneWidget,
    );
    expect(_wordBoundaryText('이 질문만 상대와 공유돼요'), findsOneWidget);
    expect(find.text('둘이 답할 질문으로 남기기'), findsOneWidget);
    expect(find.text('기억한 내용 보기'), findsNothing);
    expect(approve, findsOneWidget);
    expect(dismiss, findsOneWidget);
    expect(
      find.byKey(const Key('ai-generated-content-indicator')),
      findsOneWidget,
    );
    expect(
      tester.getRect(approve).bottom,
      lessThan(tester.getRect(dismiss).top),
    );

    await tester.tap(approve);
    await tester.pump();
    await tester.pump();

    expect(repository.followUpDecisions, [
      ('completed-question', AiDirectQuestionFollowUpDecision.approve),
    ]);
    expect(find.byKey(const Key('ai-direct-guide-character')), findsOneWidget);
  });

  testWidgets('선택 대기는 새 일반 기록과 자정 이후에도 유지하고 건너뛰면 첫 화면을 연다', (tester) async {
    final repository = _FakeDirectQuestionRepository(
      history: _history(
        questions: [_completedQuestion, _questionWithPendingFollowUp],
      ),
    );
    await _pump(tester, repository);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(AiDirectQuestionComposer)),
      listen: false,
    );
    final dismiss = find.byKey(
      const Key('ai-direct-follow-up-dismiss-completed-question'),
    );
    expect(dismiss, findsOneWidget);
    (scope.read(todayControllerProvider.notifier) as _TestDay).advance();
    await tester.pumpAndSettle();
    await tester.ensureVisible(dismiss);
    await tester.pumpAndSettle();
    await tester.tap(dismiss);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai-direct-guide-character')), findsOneWidget);
  });

  testWidgets('일반 답변은 자정에 초기화하고 기록에 보존한다', (tester) async {
    await _pump(tester, _FakeDirectQuestionRepository(history: _history()));
    await _ask(tester);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(AiDirectQuestionComposer)),
      listen: false,
    );
    expect(
      find.byKey(const Key('ai-direct-latest-question-bubble')),
      findsOneWidget,
    );
    (scope.read(todayControllerProvider.notifier) as _TestDay).advance();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai-direct-guide-character')), findsOneWidget);
    expect(
      scope
          .read(aiDirectQuestionControllerProvider)
          .requireValue
          .questions
          .single
          .id,
      _completedQuestion.id,
    );
  });

  testWidgets('shows one idle character before the first question', (
    tester,
  ) async {
    await _pump(tester, _FakeDirectQuestionRepository(history: _history()));

    expect(_wordBoundaryText('우리에 대해 궁금한 게 있어?'), findsOneWidget);
    expect(_wordBoundaryText('내가 기억하는 걸 알려줄게'), findsOneWidget);
    expect(
      find.byKey(const Key('ai-direct-suggestion-similarities')),
      findsOneWidget,
    );
    expect(find.text('질문과 답변은 나만 볼 수 있어요'), findsOneWidget);
    expect(find.byType(AppGlassSurface), findsOneWidget);
    expect(find.byKey(const Key('ai-direct-guide-character')), findsOneWidget);
    expect(find.byType(CoupleCharacterAvatar), findsOneWidget);
    expect(
      find.byKey(const Key('ai-direct-suggestion-partner-rest')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('ai-direct-suggestion-weekend')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ai-direct-inline-submit')), findsOneWidget);
  });

  testWidgets('fills and focuses the input from a starter question', (
    tester,
  ) async {
    await _pump(tester, _FakeDirectQuestionRepository(history: _history()));

    await tester.tap(
      find.byKey(const Key('ai-direct-suggestion-partner-rest')),
    );
    await tester.pump();

    final input = tester.widget<CupertinoTextField>(
      find.descendant(
        of: find.byKey(const Key('ai-direct-question-input')),
        matching: find.byType(CupertinoTextField),
      ),
    );
    expect(input.controller?.text, '지친 날엔 어떻게 해주면 좋을까?');
    expect(input.focusNode?.hasFocus, isTrue);
  });

  testWidgets('sizes the primary character from the available height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await _pump(tester, _FakeDirectQuestionRepository(history: _history()));

    final character = find.byKey(const Key('ai-direct-guide-character'));
    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );

    expect(tester.getSize(character).width, 192);

    await tester.tap(input);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    expect(tester.getSize(character).width, 160);
    expect(
      find.byKey(const Key('ai-direct-suggestion-partner-rest')),
      findsNothing,
    );

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();

    expect(tester.getSize(character).width, 192);
  });

  testWidgets('키보드 높이와 큰 글씨에 맞춰 캐릭터가 줄고 추천 질문과 입력창은 유지된다', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetViewInsets);
    await _pump(
      tester,
      _FakeDirectQuestionRepository(history: _history()),
      textScaleFactor: 1.3,
      withShell: true,
    );
    await tester.tap(find.byType(CupertinoTextField));
    await tester.pump();
    final avatar = find.byKey(const Key('ai-direct-guide-character'));
    final prompt = find.byKey(const Key('ai-direct-guide-prompt'));
    final strip = find.byKey(const Key('ai-direct-suggestion-strip'));
    final glass = find.byKey(const Key('ai-direct-input-glass'));
    double? previous;
    for (final inset in [220.0, 310.0, 365.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pump();
      final size = tester.getSize(avatar).width;
      if (previous == null) {
        expect(size, 160);
      } else {
        expect(size, lessThanOrEqualTo(previous));
      }
      previous = size;
      expect(
        tester.getRect(avatar).bottom,
        lessThan(tester.getRect(prompt).top),
      );
      expect(
        tester.getRect(prompt).bottom,
        lessThanOrEqualTo(tester.getRect(strip).top),
      );
      expect(tester.getRect(strip).bottom, lessThan(tester.getRect(glass).top));
      expect(tester.getRect(glass).bottom, closeTo(780 - inset - 8, .5));
      expect(tester.takeException(), isNull);
    }
    expect(previous, lessThan(160));
  });

  testWidgets('키보드 전환을 되돌려도 입력창이 튀지 않고 추천 질문을 골라 편집한다', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetViewInsets);
    final repository = _FakeDirectQuestionRepository(history: _history());
    await _pump(tester, repository, withShell: true);
    final input = find.byType(CupertinoTextField);
    final glass = find.byKey(const Key('ai-direct-input-glass'));
    final avatar = find.byKey(const Key('ai-direct-guide-character'));
    final focus = tester.widget<CupertinoTextField>(input).focusNode!;
    await tester.tap(input);
    await tester.pump();
    final initialSize = tester.getSize(avatar).width;
    var previousBottom = tester.getRect(glass).bottom;
    var previousInset = 0.0;
    for (final inset in [
      1.0,
      45.0,
      89.0,
      91.0,
      130.0,
      45.0,
      0.0,
      90.0,
      180.0,
      300.0,
    ]) {
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pump();
      final bottom = tester.getRect(glass).bottom;
      expect(
        (bottom - previousBottom).abs(),
        lessThanOrEqualTo((inset - previousInset).abs() + 1),
      );
      if (inset == 90) {
        expect(
          tester.getSize(avatar).width,
          inExclusiveRange(160, initialSize),
        );
      }
      expect(focus.hasFocus, isTrue);
      previousBottom = bottom;
      previousInset = inset;
    }
    final strip = find.byKey(const Key('ai-direct-suggestion-strip'));
    expect(tester.getRect(strip).bottom, lessThan(tester.getRect(glass).top));
    await tester.drag(strip, const Offset(-440, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-direct-chip-similarities')));
    await tester.pump();
    expect(
      tester.widget<CupertinoTextField>(input).controller!.text,
      '우린 어떤 점이 비슷할까?',
    );
    expect(focus.hasFocus, isTrue);
    expect(repository.submittedQuestions, isEmpty);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(strip, findsNothing);
    expect(tester.getSize(avatar).width, initialSize);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses the exhausted state in the fixed input', (tester) async {
    await _pump(
      tester,
      _FakeDirectQuestionRepository(history: _history(remainingCount: 0)),
    );

    final input = tester.widget<CupertinoTextField>(
      find.descendant(
        of: find.byKey(const Key('ai-direct-question-input')),
        matching: find.byType(CupertinoTextField),
      ),
    );
    expect(input.enabled, isFalse);
    expect(input.placeholder, '오늘 질문은 모두 사용했어');
  });

  testWidgets('keeps input focus when the keyboard inset changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await _pump(tester, _FakeDirectQuestionRepository(history: _history()));

    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );
    final editableText = find.descendant(
      of: input,
      matching: find.byType(EditableText),
    );

    expect(find.byKey(const Key('ai-direct-keyboard-accessory')), findsNothing);
    expect(find.byKey(const Key('ai-direct-submit')), findsNothing);
    expect(find.byKey(const Key('ai-direct-inline-submit')), findsOneWidget);

    await tester.tap(input);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    await tester.enterText(input, '우리에게 물어볼 게 있어');
    await tester.pump();

    expect(
      tester.widget<EditableText>(editableText).focusNode.hasFocus,
      isTrue,
    );
    final glass = find.byKey(const Key('ai-direct-input-glass'));
    final submit = find.byKey(const Key('ai-direct-inline-submit'));
    expect(find.byKey(const Key('ai-direct-keyboard-accessory')), findsNothing);
    expect(tester.getRect(glass).bottom, closeTo(392, 0.5));
    expect(find.text('13 / 300'), findsNothing);
    expect(
      tester.getCenter(submit).dy,
      closeTo(tester.getCenter(glass).dy, .5),
    );
    expect(tester.getCenter(input).dy, closeTo(tester.getCenter(glass).dy, .5));
    await tester.enterText(input, '가' * 269);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai-direct-character-count')), findsNothing);
    await tester.enterText(input, '가' * 270);
    await tester.pumpAndSettle();
    final count = find.text('270 / 300');
    expect(
      tester.getRect(count).top,
      greaterThanOrEqualTo(tester.getRect(glass).bottom),
    );
    expect(tester.getCenter(count).dx, greaterThan(tester.getCenter(glass).dx));
    expect(find.descendant(of: glass, matching: submit), findsOneWidget);
    expect(find.descendant(of: glass, matching: input), findsOneWidget);
    expect(find.byTooltip('물어보기'), findsOneWidget);
    final submitButton = tester.widget<IconButton>(submit);
    expect(
      submitButton.style?.backgroundColor?.resolve({}),
      AppColors.brandAction,
    );
  });

  testWidgets('scrolls the conversation without dismissing the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await _pump(
      tester,
      _FakeDirectQuestionRepository(
        history: _history(questions: [_questionWithPendingFollowUp]),
      ),
    );

    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );
    expect(tester.widget<CupertinoTextField>(input).minLines, 1);
    expect(tester.widget<CupertinoTextField>(input).maxLines, 2);

    await tester.tap(input);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    final inputDock = tester.widget<Padding>(
      find.byKey(const Key('ai-direct-question-input-dock')),
    );

    expect(
      find.byKey(const Key('ai-direct-question-conversation')),
      findsOneWidget,
    );
    expect(find.byType(CoupleCharacterAvatar), findsOneWidget);
    expect(tester.widget<CupertinoTextField>(input).minLines, 1);
    expect(tester.widget<CupertinoTextField>(input).maxLines, 3);
    expect((inputDock.padding as EdgeInsets).bottom, 8);

    final editableText = tester.widget<EditableText>(
      find.descendant(of: input, matching: find.byType(EditableText)),
    );
    final scrollable = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const Key('ai-direct-question-conversation')),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    expect(scrollable.position.maxScrollExtent, greaterThan(0));

    await tester.drag(
      find.byKey(const Key('ai-direct-question-content')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();

    expect(editableText.focusNode.hasFocus, isTrue);
    expect(scrollable.position.pixels, greaterThan(0));

    final character = find.byType(CoupleCharacterAvatar);
    expect(
      tester.getRect(character).bottom,
      lessThanOrEqualTo(tester.getRect(input).top),
    );
  });

  testWidgets('restores the dock after the keyboard closes', (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await _pump(
      tester,
      _FakeDirectQuestionRepository(history: _history()),
      withShell: true,
    );

    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );

    await tester.tap(input);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    var inputDock = tester.widget<Padding>(
      find.byKey(const Key('ai-direct-question-input-dock')),
    );
    expect((inputDock.padding as EdgeInsets).bottom, 8);
    expect(tester.widget<CupertinoTextField>(input).minLines, 1);

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();

    inputDock = tester.widget<Padding>(
      find.byKey(const Key('ai-direct-question-input-dock')),
    );
    expect((inputDock.padding as EdgeInsets).bottom, 104);
    expect(tester.widget<CupertinoTextField>(input).minLines, 1);
    expect(tester.widget<CupertinoTextField>(input).maxLines, 2);
  });

  testWidgets('aligns the iOS input clearance with the bottom dock', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeDirectQuestionRepository(history: _history()),
      platform: TargetPlatform.iOS,
      bottomViewPadding: 34,
      withShell: true,
    );

    final inputDock = tester.widget<Padding>(
      find.byKey(const Key('ai-direct-question-input-dock')),
    );

    expect((inputDock.padding as EdgeInsets).bottom, 120);
  });

  testWidgets('preserves the Android input clearance above the system inset', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeDirectQuestionRepository(history: _history()),
      platform: TargetPlatform.android,
      bottomViewPadding: 48,
      withShell: true,
    );

    final inputDock = tester.widget<Padding>(
      find.byKey(const Key('ai-direct-question-input-dock')),
    );

    expect((inputDock.padding as EdgeInsets).bottom, 152);
  });

  testWidgets('dismisses the keyboard after a completed content tap', (
    tester,
  ) async {
    await _pump(tester, _FakeDirectQuestionRepository(history: _history()));

    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );
    final editableText = tester.widget<EditableText>(
      find.descendant(of: input, matching: find.byType(EditableText)),
    );

    await tester.tap(input);
    await tester.pump();
    expect(editableText.focusNode.hasFocus, isTrue);

    await tester.tap(find.byKey(const Key('ai-direct-question-content')));
    await tester.pump();

    expect(editableText.focusNode.hasFocus, isFalse);
  });

  testWidgets('submits from the glass input with the keyboard open', (
    tester,
  ) async {
    addTearDown(tester.view.resetViewInsets);
    final repository = _FakeDirectQuestionRepository(history: _history());
    await _pump(tester, repository);

    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );
    await tester.tap(input);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    await tester.enterText(input, '이번 주말에는 어떤 시간을 보내면 좋을까?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('ai-direct-inline-submit')));
    await tester.pump();
    await tester.pump();

    expect(repository.submittedQuestions, ['이번 주말에는 어떤 시간을 보내면 좋을까?']);
    expect(tester.widget<CupertinoTextField>(input).controller?.text, isEmpty);
    expect(find.byKey(const Key('ai-direct-keyboard-accessory')), findsNothing);
  });

  testWidgets('submits from the persistent action without a soft keyboard', (
    tester,
  ) async {
    final repository = _FakeDirectQuestionRepository(history: _history());
    await _pump(tester, repository);

    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );
    await tester.enterText(input, '상대는 어떤 순간에 가장 편안해할까?');
    await tester.pump();
    await tester.tap(find.byKey(const Key('ai-direct-inline-submit')));
    await tester.pump();
    await tester.pump();

    expect(repository.submittedQuestions, ['상대는 어떤 순간에 가장 편안해할까?']);
    expect(tester.widget<CupertinoTextField>(input).controller?.text, isEmpty);
  });

  testWidgets(
    'shows the character thinking while the latest answer is pending',
    (tester) async {
      await _pump(
        tester,
        _FakeDirectQuestionRepository(
          history: _history(
            questions: [
              AiDirectQuestionEntry(
                id: 'pending-question',
                questionText: '생각 중인 질문',
                status: AiDirectQuestionStatus.processing,
                resultKind: null,
                answerText: null,
                followUp: null,
                failureCode: null,
                createdAt: DateTime.utc(2026, 7, 24),
                answeredAt: null,
              ),
            ],
          ),
        ),
        settle: false,
      );

      expect(_wordBoundaryText('답을 생각하는 중'), findsOneWidget);
      expect(
        find.byKey(const Key('ai-direct-answer-thinking-dots')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<CoupleCharacterAvatar>(
              find.byKey(
                const Key('ai-direct-answer-character-pending-question'),
              ),
            )
            .size,
        40,
      );
      expect(
        find.byKey(const Key('ai-generated-content-indicator')),
        findsNothing,
      );
    },
  );

  testWidgets('wraps content without overflow at a large text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(
      tester,
      _FakeDirectQuestionRepository(
        history: _history(questions: [_questionWithPendingFollowUp]),
      ),
      textScaleFactor: 1.8,
    );

    expect(tester.takeException(), isNull);
  });
}

Finder _wordBoundaryText(String text) {
  return find.byWidgetPredicate(
    (widget) => widget is WordBoundaryText && widget.text == text,
  );
}

Future<void> _ask(WidgetTester tester) async {
  await tester.enterText(
    find.byType(CupertinoTextField),
    _completedQuestion.questionText,
  );
  await tester.pump();
  await tester.tap(find.byKey(const Key('ai-direct-inline-submit')));
  await tester.pumpAndSettle();
}

class _TestDay extends TodayController {
  @override
  DateTime build() => DateTime(2026, 7, 24);
  void advance() => state = state.add(const Duration(days: 1));
}

Future<void> _pump(
  WidgetTester tester,
  AiDirectQuestionRepository repository, {
  SafetyReportRepository? safetyReportRepository,
  double textScaleFactor = 1,
  TargetPlatform? platform,
  double? bottomViewPadding,
  bool settle = true,
  bool withShell = false,
}) async {
  final composerController = AiDirectQuestionComposerController();
  addTearDown(composerController.dispose);
  final composer = AiDirectQuestionComposer(controller: composerController);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        todayControllerProvider.overrideWith(_TestDay.new),
        aiDirectQuestionRepositoryProvider.overrideWithValue(repository),
        if (safetyReportRepository != null)
          safetyReportRepositoryProvider.overrideWithValue(
            safetyReportRepository,
          ),
      ],
      child: MaterialApp(
        theme: platform == null ? null : ThemeData(platform: platform),
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: TextScaler.linear(textScaleFactor),
              padding: bottomViewPadding == null
                  ? null
                  : mediaQuery.padding.copyWith(bottom: bottomViewPadding),
              viewPadding: bottomViewPadding == null
                  ? null
                  : mediaQuery.viewPadding.copyWith(bottom: bottomViewPadding),
            ),
            child: child!,
          );
        },
        home: withShell
            ? AppShell(location: '/ai', child: composer)
            : SizedBox(
                width: 400,
                height: 700,
                child: AppKeyboardDismissScope(
                  child: Builder(
                    builder: (context) => AppKeyboardVisibility(
                      isVisible: MediaQuery.viewInsetsOf(context).bottom > 0,
                      child: Scaffold(body: composer),
                    ),
                  ),
                ),
              ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

AiDirectQuestionHistory _history({
  List<AiDirectQuestionEntry> questions = const [],
  int remainingCount = 2,
}) {
  return AiDirectQuestionHistory(
    dailyLimit: 3,
    remainingCount: remainingCount,
    questions: questions,
  );
}

final _completedQuestion = AiDirectQuestionEntry(
  id: 'answer-id',
  questionText: '우리 둘은 쉬는 날에 뭘 하면 잘 맞을까?',
  status: AiDirectQuestionStatus.completed,
  resultKind: AiDirectQuestionResultKind.answered,
  answerText: '가볍게 걸으며 이야기하는 시간이 잘 어울려',
  followUp: null,
  failureCode: null,
  createdAt: DateTime.utc(2026, 7, 24),
  answeredAt: DateTime.utc(2026, 7, 24, 0, 1),
);

final _questionWithPendingFollowUp = _followUpQuestion(
  AiDirectQuestionFollowUpStatus.pending,
);

AiDirectQuestionEntry _followUpQuestion(
  AiDirectQuestionFollowUpStatus status,
) => AiDirectQuestionEntry(
  id: 'completed-question',
  questionText: '상대는 쉬는 날에 뭘 하고 싶어 할까?',
  status: AiDirectQuestionStatus.completed,
  resultKind: AiDirectQuestionResultKind.insufficient,
  answerText: '아직은 잘 모르겠어',
  followUp: AiDirectQuestionFollowUp(
    id: 'follow-up-1',
    questionText: '쉬는 날 함께 해보고 싶은 건 뭐야?',
    status: status,
    sharedQuestionId: status == AiDirectQuestionFollowUpStatus.approved
        ? 'shared-id'
        : null,
  ),
  failureCode: null,
  createdAt: DateTime.utc(2026, 7, 24),
  answeredAt: DateTime.utc(2026, 7, 24, 0, 1),
);

class _FakeDirectQuestionRepository implements AiDirectQuestionRepository {
  _FakeDirectQuestionRepository({required this.history});

  AiDirectQuestionHistory history;
  final List<String> submittedQuestions = [];
  final followUpDecisions = <(String, AiDirectQuestionFollowUpDecision)>[];

  @override
  Future<void> deleteQuestion(String questionId) async {}

  @override
  Future<AiDirectQuestionHistory> fetchHistory() async => history;

  @override
  Future<void> decideFollowUp(
    String questionId,
    AiDirectQuestionFollowUpDecision decision,
  ) async {
    followUpDecisions.add((questionId, decision));
    history = _history(
      questions: [
        _followUpQuestion(
          decision == AiDirectQuestionFollowUpDecision.approve
              ? AiDirectQuestionFollowUpStatus.approved
              : AiDirectQuestionFollowUpStatus.dismissed,
        ),
      ],
    );
  }

  @override
  Future<void> submitQuestion(String questionText) async {
    submittedQuestions.add(questionText);
    history = AiDirectQuestionHistory(
      dailyLimit: history.dailyLimit,
      remainingCount: history.remainingCount - 1,
      questions: [_completedQuestion, ...history.questions],
    );
  }
}

class _FakeSafetyReportRepository implements SafetyReportRepository {
  final List<SafetyReportRequest> requests = [];

  @override
  Future<void> submit(SafetyReportRequest request) async {
    requests.add(request);
  }
}
