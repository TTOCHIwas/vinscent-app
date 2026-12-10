import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_page_header.dart';
import 'package:vinscent/core/presentation/widgets/app_answer_input.dart';
import 'package:vinscent/core/presentation/widgets/character_speech_message.dart';
import 'package:vinscent/core/presentation/widgets/record_date_label.dart';
import 'package:vinscent/core/theme/app_text_styles.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/ai/presentation/widgets/ai_character_speech_row.dart';
import 'package:vinscent/features/ai/presentation/widgets/ai_generated_content_indicator.dart';
import 'package:vinscent/features/characters/presentation/widgets/couple_character_avatar.dart';
import 'package:vinscent/features/questions/presentation/widgets/question_answer_sections.dart';
import 'package:vinscent/features/questions/presentation/widgets/question_answer_prompt.dart';
import 'package:vinscent/features/questions/presentation/widgets/character_speech_prompt.dart';
import 'package:vinscent/features/monthly_retrospective/application/monthly_retrospective_controller.dart';
import 'package:vinscent/features/monthly_retrospective/data/monthly_retrospective.dart';
import 'package:vinscent/features/monthly_retrospective/data/monthly_retrospective_repository.dart';
import 'package:vinscent/features/monthly_retrospective/presentation/monthly_retrospective_screen.dart';
import 'package:vinscent/features/monthly_retrospective/presentation/widgets/monthly_card_scatter.dart';
import 'package:vinscent/features/monthly_retrospective/presentation/widgets/monthly_retrospective_section.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';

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

  testWidgets('큰 세로 태블릿에서도 기존 대화 읽기 폭 제한을 유지한다', (tester) async {
    await _pump(tester, width: 1200, height: 1600, longAnswers: true);
    final reading = tester.getRect(
      find.byKey(const Key('monthly-conversation-reading')),
    );
    expect(reading.width, 760);
    final comment = tester.getRect(
      find.byKey(const Key('monthly-conversation-comment')),
    );
    expect(reading.bottom, lessThan(comment.top));
    expect(tester.takeException(), isNull);
  });

  for (final count in [0, 24]) {
    testWidgets('카드 유무와 관계없이 가로 회고는 기존 세로 독을 표시한다: $count', (tester) async {
      await _pump(tester, width: 1240, height: 790, galleryCount: count);
      final bar = tester.widget<AppBottomBar>(find.byType(AppBottomBar));
      expect(bar.vertical, isTrue);
      expect(
        tester.getRect(find.byKey(const Key('shell-floating-dock'))).right,
        greaterThan(1100),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('긴 답변을 읽기 시작할 때도 오른쪽 캐릭터 안내가 함께 보인다', (tester) async {
    await _pump(tester, width: 1240, height: 790, longAnswers: true);
    final reading = find.byKey(const Key('monthly-conversation-reading'));
    final comment = find.byKey(const Key('monthly-conversation-comment'));
    await tester.ensureVisible(reading);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(reading).height,
      greaterThan(tester.getRect(comment).height * 2),
    );
    expect(
      find
          .descendant(of: comment, matching: find.byType(CoupleCharacterAvatar))
          .hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(1240, 790), const Size(390, 844)]) {
    testWidgets('카드가 없어도 기존 카드 외형과 안내를 유지한다: $size', (tester) async {
      await _pump(
        tester,
        width: size.width,
        height: size.height,
        galleryCount: 0,
      );
      final empty = find.byKey(const Key('monthly-empty-card'));
      expect(empty, findsOneWidget);
      expect(
        find.descendant(of: empty, matching: find.text('등록된 카드가 없어요')),
        findsOneWidget,
      );
      final card = tester.widget<StoryCardPreviewSurface>(empty);
      expect(card.onTap, isNull);
      expect(tester.getSize(empty).aspectRatio, closeTo(.8, .001));
      final information = tester.getRect(
        find.byKey(const Key('monthly-overview-information')),
      );
      if (size.width > size.height) {
        expect(tester.getRect(empty).right, lessThan(information.left));
      } else {
        expect(tester.getRect(empty).bottom, lessThan(information.top));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('가로 대화는 제목과 답변 왼쪽, 안내 위 캐릭터 오른쪽으로 배치한다', (tester) async {
    await _pump(tester, width: 1240, height: 790);
    final reading = find.byKey(const Key('monthly-conversation-reading'));
    final comment = find.byKey(const Key('monthly-conversation-comment'));
    expect(reading, findsOneWidget);
    expect(comment, findsOneWidget);
    expect(
      tester.getRect(reading).right,
      lessThan(tester.getRect(comment).left),
    );
    expect(
      find.descendant(of: reading, matching: find.text('다시 함께하고 싶은 순간은?')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: reading,
        matching: find.byType(QuestionAnswerDisplaySection),
      ),
      findsNWidgets(2),
    );
    final speech = tester.getRect(
      find.descendant(
        of: comment,
        matching: find.byType(CharacterSpeechMessage),
      ),
    );
    final avatar = tester.getRect(
      find.descendant(
        of: comment,
        matching: find.byType(CoupleCharacterAvatar),
      ),
    );
    expect(speech.bottom, lessThan(avatar.top));
    expect(avatar.width, 260);
    final prompt = tester.widget<CharacterSpeechPrompt>(comment);
    expect(prompt.speechText, '지난달 함께 길게 남긴 말이야. 천천히 다시 읽어볼까?');
    expect(prompt.speechTextStyle, AppTextStyles.homeQuestionBubble);
    expect(find.byKey(const Key('shell-floating-dock')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(740, 400), const Size(1240, 790)]) {
    testWidgets('가로 입력창과 저장 버튼은 독 터치 영역과 겹치지 않는다: $size', (tester) async {
      await _pump(tester, width: size.width, height: size.height);
      final input = find.byType(CupertinoTextField);
      await tester.ensureVisible(input);
      await tester.enterText(input, '다음 달에도 함께 산책하기');
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, '마음 남기기');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      final dock = tester.getRect(find.byKey(const Key('shell-floating-dock')));
      expect(tester.getRect(input).overlaps(dock), isFalse);
      expect(tester.getRect(save).overlaps(dock), isFalse);
      expect(save.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [const Size(1240, 790), const Size(720, 900)]) {
    testWidgets('월간 회고의 본문과 입력은 접힘 경계를 피한다: $size', (tester) async {
      final hinge = Rect.fromLTWH(size.width / 2 - 10, 0, 20, size.height);
      await _pump(
        tester,
        width: size.width,
        height: size.height,
        features: [
          ui.DisplayFeature(
            bounds: hinge,
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureHalfOpened,
          ),
        ],
      );
      for (final key in [
        'monthly-overview-information',
        'monthly-conversation',
        'monthly-memories',
        'monthly-reflection',
      ]) {
        expect(tester.getRect(find.byKey(Key(key))).overlaps(hinge), isFalse);
      }
      await tester.ensureVisible(find.byType(CupertinoTextField));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoTextField).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('가로 회고는 첫 구간만 나누고 카드 모음도 함께 스크롤한다', (tester) async {
    await _pump(tester, width: 1240, height: 790);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SingleChildScrollView && widget.key is PageStorageKey,
      ),
      findsOneWidget,
    );
    final overview = find.byKey(const Key('monthly-overview'));
    final photos = find.descendant(
      of: overview,
      matching: find.byType(MonthlyCardScatter),
    );
    expect(photos, findsOneWidget);
    final information = tester.getRect(
      find.byKey(const Key('monthly-overview-information')),
    );
    expect(tester.getRect(photos).right, lessThan(information.left));
    expect(tester.getRect(overview).height, lessThan(500));
    final moments = [
      for (final day in [5, 14, 27])
        tester.getRect(
          find.byKey(ValueKey('monthly-moment-${DateTime(2026, 9, day)}')),
        ),
    ];
    expect(moments[0].top, moments[1].top);
    expect(moments[1].top, moments[2].top);
    expect(moments[0].right, lessThan(moments[1].left));
    await tester.ensureVisible(find.byType(CupertinoTextField));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(photos).bottom,
      lessThan(tester.getRect(find.byType(AppPageHeader)).bottom),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('마음 남기기는 큰 질문 캐릭터와 문서형 입력창을 재사용한다', (tester) async {
    await _pump(tester, width: 1240, height: 790);
    final prompt = find.byType(QuestionAnswerPrompt);
    expect(prompt, findsOneWidget);
    final question = tester.getRect(
      find.descendant(
        of: prompt,
        matching: find.byType(CharacterSpeechMessage),
      ),
    );
    final avatar = tester.getRect(
      find.descendant(of: prompt, matching: find.byType(CoupleCharacterAvatar)),
    );
    expect(avatar.width, 260);
    expect(question.bottom, lessThan(avatar.top));
    final input = tester.getRect(find.byType(CupertinoTextField));
    expect(tester.getRect(prompt).right, lessThan(input.left));
    expect(
      tester.widget<AppAnswerInput>(find.byType(AppAnswerInput)).presentation,
      AppAnswerInputPresentation.document,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('회전과 키보드 전환에도 작성 내용과 입력 포커스를 유지한다', (tester) async {
    await _pump(tester, width: 1240, height: 790);
    final input = find.byType(CupertinoTextField);
    await tester.ensureVisible(input);
    await tester.enterText(input, '다음 달에도 함께 산책하기');
    final field = tester.widget<CupertinoTextField>(input);
    final controller = field.controller;
    final focus = field.focusNode!;
    expect(focus.hasFocus, isTrue);
    tester.view.physicalSize = const Size(790, 1240);
    await tester.pumpAndSettle();
    expect(
      tester.widget<CupertinoTextField>(input).controller,
      same(controller),
    );
    expect(focus.hasFocus, isTrue);
    expect(controller!.text, '다음 달에도 함께 산책하기');
    final prompt = find.byType(QuestionAnswerPrompt);
    expect(tester.getRect(prompt).bottom, lessThan(tester.getRect(input).top));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.widget<QuestionAnswerPrompt>(prompt).compact, isTrue);
    expect(focus.hasFocus, isTrue);
    expect(controller.text, '다음 달에도 함께 산책하기');
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('one vertical recap keeps its header fixed at width $width', (
      tester,
    ) async {
      await _pump(tester, width: width);
      expect(find.byType(PageView), findsNothing);
      expect(find.byKey(const Key('monthly-page-control')), findsNothing);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      final header = tester.getRect(find.byType(AppPageHeader));
      expect(header.height, 56);
      expect(header.top, 56);
      expect(tester.getCenter(find.byTooltip('뒤로가기')), const Offset(44, 84));
      expect(
        tester.widget<Text>(find.text('2026년 09월')).style,
        AppTextStyles.pageTitle,
      );
      expect(
        tester.getCenter(find.text('2026년 09월')).dx,
        closeTo(width / 2, 0.01),
      );
      final information = tester.getRect(
        find.byKey(const Key('monthly-overview-information')),
      );
      final overview = tester.getRect(
        find.byKey(const Key('monthly-overview')),
      );
      final conversation = tester.getRect(
        find.byKey(const Key('monthly-conversation')),
      );
      final memories = tester.getRect(
        find.byKey(const Key('monthly-memories')),
      );
      final reflection = tester.getRect(
        find.byKey(const Key('monthly-reflection')),
      );
      expect(information.bottom, closeTo(overview.bottom, 0.01));
      _expectBalancedPile(tester);
      expect(conversation.top - overview.bottom, closeTo(64, 0.01));
      expect(memories.top - conversation.bottom, closeTo(64, 0.01));
      expect(reflection.top - memories.bottom, closeTo(64, 0.01));
      final sectionHeaders = tester
          .widgetList<MonthlySectionHeader>(find.byType(MonthlySectionHeader))
          .toList();
      expect(sectionHeaders.map((header) => header.title), [
        '그날의 기억',
        '마음 남기기',
      ]);
      expect(sectionHeaders.map((header) => header.description), [
        '사진이 남아 있는 날 중 최대 세 날의 기록을 골랐어요.',
        '같은 질문에 각자의 답을 남기며 한 달을 마무리해요.',
      ]);
      expect(find.text('지난달 우리 이야기'), findsNothing);
      expect(find.text('우리의 답'), findsNothing);
      final contentTitle = tester.getRect(
        find.byKey(const Key('monthly-overview-title')),
      );
      final statistics = tester.getRect(
        find.byKey(const Key('monthly-overview-statistics')),
      );
      final summary = tester.getRect(
        find.byKey(const Key('monthly-overview-summary')),
      );
      expect(statistics.top - contentTitle.bottom, closeTo(24, 0.01));
      expect(summary.top - statistics.bottom, closeTo(32, 0.01));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('monthly-overview-title')))
            .style,
        AppTextStyles.contentTitle,
      );
      expect(
        tester.widget<Text>(find.text('18개')).style,
        AppTextStyles.pageTitle,
      );
      expect(tester.widget<Text>(find.text('남긴 카드')).style?.fontSize, 14);
      expect(
        tester.widget<Text>(find.text('그날의 기억')).style,
        AppTextStyles.sectionTitle,
      );
      expect(
        tester.widget<Text>(find.text('둘이 가장 길게 답한 질문')).style?.fontSize,
        14,
      );
      expect(
        tester.widget<RecordDateLabel>(find.byType(RecordDateLabel)).date,
        DateTime(2026, 9, 14),
      );
      expect(find.text('2026 · 월요일'), findsOneWidget);
      expect(
        tester.widget<RecordDateLabel>(find.byType(RecordDateLabel)).annotation,
        '둘이 가장 길게 답한 질문',
      );
      for (final row in tester.widgetList<AiCharacterSpeechRow>(
        find.byType(AiCharacterSpeechRow),
      )) {
        expect(row.characterSize, 96);
      }
      final avatars = find.byType(CoupleCharacterAvatar);
      final messages = find.byType(CharacterSpeechMessage);
      final firstAvatar = tester.getRect(avatars.first);
      expect(firstAvatar.left, 24);
      for (var index = 0; index < 1; index++) {
        expect(tester.getRect(avatars.at(index)).left, firstAvatar.left);
        final message = tester.getRect(messages.at(index));
        final row = find.byType(AiCharacterSpeechRow).at(index);
        final area = tester.getRect(
          find.descendant(
            of: row,
            matching: find.byKey(const Key('character-speech-message-area')),
          ),
        );
        final group = tester.getRect(
          find.descendant(of: row, matching: find.byType(AiGeneratedContent)),
        );
        expect(area.width, closeTo(width - 48 - 108, 0.01));
        expect(group.center.dx, closeTo(area.center.dx, 0.01));
        expect(message.width, lessThanOrEqualTo(area.width));
      }
      final save = tester.getRect(find.widgetWithText(FilledButton, '마음 남기기'));
      final input = tester.getRect(find.byType(CupertinoTextField));
      expect(save.left, input.left);
      expect(save.right, input.right);
      final moment = find.byKey(
        ValueKey('monthly-moment-${DateTime(2026, 9, 5)}'),
      );
      final cards = tester.getRect(
        find.descendant(of: moment, matching: find.byType(MonthlyCardScatter)),
      );
      final question = tester.getRect(find.text('오늘 가장 기억에 남는 순간은?'));
      expect(cards.right, lessThan(question.left));
      await tester.ensureVisible(find.byType(CupertinoTextField));
      await tester.pumpAndSettle();
      expect(_position(tester).pixels, greaterThan(0));
      expect(tester.getRect(find.byType(AppPageHeader)), header);
      expect(tester.takeException(), isNull);
    });
  }

  for (final count in [0, 1, 2, 3, 4, 8, 10, 20, 24]) {
    testWidgets('overview keeps natural content height with $count cards', (
      tester,
    ) async {
      await _pump(tester, galleryCount: count);
      final information = tester.getRect(
        find.byKey(const Key('monthly-overview-information')),
      );
      expect(
        information.bottom,
        closeTo(
          tester.getRect(find.byKey(const Key('monthly-overview'))).bottom,
          0.01,
        ),
      );
      if (count > 0) {
        _expectBalancedPile(tester);
      }
      expect(_position(tester).maxScrollExtent, greaterThan(0));
      expect(tester.takeException(), isNull);
    });
  }

  for (final (count, aspectRatio) in [(3, 1.5), (12, 1.5), (24, 8 / 21)]) {
    testWidgets('balances rotated cards: $count cards at ratio $aspectRatio', (
      tester,
    ) async {
      await _pump(
        tester,
        width: 320,
        galleryCount: count,
        galleryAspectRatio: aspectRatio,
        textScale: 1.6,
      );
      _expectBalancedPile(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('preview failure leaves retry reachable above the information', (
    tester,
  ) async {
    await _pump(tester, previewFailure: true);
    final retry = find.text('카드 미리보기 다시 불러오기').hitTestable();
    expect(retry.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(retry).bottom,
      lessThan(
        tester
            .getRect(find.byKey(const Key('monthly-overview-information')))
            .top,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'long original answers stay complete and the reflection remains reachable',
    (tester) async {
      await _pump(tester, longAnswers: true);
      final answers = tester.widgetList<QuestionAnswerDisplaySection>(
        find.byType(QuestionAnswerDisplaySection),
      );
      expect(
        answers.where((answer) => answer.body == _answer(true)),
        hasLength(2),
      );
      await tester.ensureVisible(find.byType(CupertinoTextField));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoTextField).hitTestable(), findsOneWidget);
      expect(_position(tester).pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('large text and keyboard keep input and save clear of the dock', (
    tester,
  ) async {
    await _pump(tester, width: 320, textScale: 1.6, keyboardHeight: 300);
    _expectBalancedPile(tester);
    final date = tester.getRect(find.text('9월 14일').first);
    final annotation = tester.getRect(find.text('둘이 가장 길게 답한 질문'));
    expect(annotation.top, greaterThanOrEqualTo(date.bottom));
    expect(annotation.right, lessThanOrEqualTo(296));
    final title = tester.getRect(find.text('2026년 09월'));
    expect(
      title.left,
      greaterThanOrEqualTo(tester.getRect(find.byTooltip('뒤로가기')).right),
    );
    await tester.ensureVisible(find.byType(CupertinoTextField));
    await tester.enterText(find.byType(CupertinoTextField), '다음 달에도 함께 산책하기');
    final save = find.widgetWithText(FilledButton, '마음 남기기');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    expect(save.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(save).width,
      tester.getRect(find.byType(CupertinoTextField)).width,
    );
    expect(
      tester.getRect(save).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(AppBottomBar)).top),
    );
    expect(
      tester
          .widget<CupertinoTextField>(find.byType(CupertinoTextField))
          .controller!
          .text,
      '다음 달에도 함께 산책하기',
    );
    expect(tester.takeException(), isNull);
  });
}

void _expectBalancedPile(WidgetTester tester) {
  final header = tester.getRect(find.byType(AppPageHeader));
  final title = tester.getRect(find.byKey(const Key('monthly-overview-title')));
  final cards = find.descendant(
    of: find.byKey(const Key('monthly-overview')),
    matching: find.byType(StoryCardPreviewSurface),
  );
  Rect? paintedBounds;
  for (final element in cards.evaluate()) {
    final box = element.findRenderObject()! as RenderBox;
    final transform = box.getTransformTo(null);
    var localBounds = Offset.zero & box.size;
    for (final shadow in StoryCardPreviewSurface.shadows) {
      localBounds = localBounds.expandToInclude(
        (Offset.zero & box.size)
            .shift(shadow.offset)
            .inflate(shadow.spreadRadius + shadow.blurSigma * 3),
      );
    }
    final bounds = MatrixUtils.transformRect(transform, localBounds);
    paintedBounds = paintedBounds?.expandToInclude(bounds) ?? bounds;
  }
  final bounds = paintedBounds!;
  final above = bounds.top - header.bottom;
  final below = title.top - bounds.bottom;
  expect(above, greaterThanOrEqualTo(11.99));
  expect(below, greaterThanOrEqualTo(31.99));
  expect(bounds.left, greaterThanOrEqualTo(23.99));
  expect(
    bounds.right,
    lessThanOrEqualTo(tester.getSize(find.byType(AppShell)).width - 23.99),
  );
}

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

Future<void> _pump(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  bool longAnswers = false,
  double textScale = 1,
  double keyboardHeight = 0,
  int galleryCount = 24,
  double galleryAspectRatio = 0.8,
  bool previewFailure = false,
  List<ui.DisplayFeature> features = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        monthlyRetrospectiveControllerProvider.overrideWithBuild(
          (ref, notifier) async =>
              _fixture(longAnswers, galleryCount, galleryAspectRatio),
        ),
        monthlyRetrospectiveRepositoryProvider.overrideWithValue(
          _Repository(fail: previewFailure),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            displayFeatures: features,
            viewInsets: keyboardHeight > 0
                ? EdgeInsets.only(bottom: keyboardHeight)
                : MediaQuery.viewInsetsOf(context),
          ),
          child: child!,
        ),
        home: AppShell(
          location: '/monthly',
          child: MonthlyRetrospectiveScreen(
            key: GlobalKey<MonthlyRetrospectiveScreenState>(),
            onBack: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _answer(bool long) => long
    ? List.filled(80, '같이 커피 마시면서 하루 이야기를 나눴어.').join('\n')
    : '같이 커피 마시며 하루 이야기를 나눈 시간.';

Map<String, Object?> _card(int i, [double aspectRatio = 0.8]) => {
  'id': 'c$i',
  'date': '2026-09-${(i + 1).toString().padLeft(2, '0')}',
  'author_user_id': i.isEven ? 'a' : 'b',
  'preview_path': 'preview-$i',
  'aspect_ratio': aspectRatio,
  'card_type': 'polaroid',
  'layout_version': 2,
};

MonthlyRetrospective _fixture(
  bool long,
  int galleryCount,
  double aspectRatio,
) => MonthlyRetrospective.fromJson({
  'couple_id': 'c',
  'month': '2026-09-01',
  'available_until': '2026-11-01T00:00:00Z',
  'recorded_days': 12,
  'card_count': 18,
  'card_count_complete': true,
  'completed_questions': 8,
  'has_records': true,
  'ai_enabled': true,
  'title': '평범한 하루에 남긴 우리의 9월',
  'summary': '서로의 할 일을 응원하고, 커피를 마시며 쉬었던 이야기를 남겼어. 다음 달에도 함께 산책하고 싶다고 적었어.',
  'content_status': 'ready',
  'gallery': [for (var i = 0; i < galleryCount; i++) _card(i, aspectRatio)],
  'moments': [
    for (final entry in [
      (5, '오늘 가장 기억에 남는 순간은?'),
      (14, '이번 주 서로에게 고마웠던 일은?'),
      (27, '다시 함께하고 싶은 일은?'),
    ])
      {
        'date': '2026-09-${entry.$1.toString().padLeft(2, '0')}',
        'question': entry.$2,
        'cards': [_card(0), _card(1)],
      },
  ],
  'conversation': {
    'date': '2026-09-14',
    'question': '다시 함께하고 싶은 순간은?',
    'my_answer': _answer(long),
    'partner_answer': _answer(long),
    'partner_answer_id': 'a2',
  },
  'reflection': {
    'id': 'r',
    'question': '다음 달 함께 이어가고 싶은 일상은 뭐야?',
    'source': 'ai',
    'my_answer': null,
    'partner_answer': null,
    'partner_answer_exists': false,
    'version': 0,
  },
});

class _Repository implements MonthlyRetrospectiveRepository {
  _Repository({this.fail = false});
  final bool fail;
  @override
  Future<Map<String, String>> previewUrls(
    Iterable<RetrospectiveCard> cards,
  ) async {
    if (fail) throw StateError('preview unavailable');
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
