// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:vinscent/features/ai/presentation/widgets/ai_generated_content_indicator.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/core/presentation/widgets/character_speech_bubble.dart';
import 'package:vinscent/core/storage/image_bytes_cache.dart';
import 'package:vinscent/core/presentation/widgets/character_speech_message.dart';
import 'package:vinscent/core/date/today_controller.dart';
import 'package:vinscent/core/questions/daily_question.dart';
import 'package:vinscent/core/questions/daily_question_answer_state.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/features/ai/application/ai_current_location_service.dart';
import 'package:vinscent/features/ai/application/ai_learning_controller.dart';
import 'package:vinscent/features/ai/application/ai_question_feedback_provider.dart';
import 'package:vinscent/features/ai/data/ai_learning_dashboard.dart';
import 'package:vinscent/features/ai/data/ai_proactive_suggestion.dart';
import 'package:vinscent/features/ai/data/ai_proactive_suggestion_repository.dart';
import 'package:vinscent/features/ai/data/ai_proactive_suggestion_store.dart';
import 'package:vinscent/features/characters/presentation/widgets/couple_character_avatar.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/couple/data/couple.dart';
import 'package:vinscent/features/home/application/home_guide.dart';
import 'package:vinscent/features/home/data/home_letter_repository.dart';
import 'package:vinscent/features/home/data/home_feedback_impression_store.dart';
import 'package:vinscent/features/home/presentation/home_screen.dart';
import 'package:vinscent/features/home/presentation/widgets/home_shared_recording_scene.dart';
import 'package:vinscent/features/recordings/presentation/widgets/home_recording_artwork_layer.dart';
import 'package:vinscent/features/story_loops/presentation/story_card_editor_page_builder.dart';
import 'package:vinscent/features/home/presentation/widgets/home_guide_rotator.dart';
import 'package:vinscent/features/home/presentation/widgets/transient_home_feedback_presenter.dart';
import 'package:vinscent/features/profile/application/profile_controller.dart';
import 'package:vinscent/features/profile/data/user_profile.dart';
import 'package:vinscent/features/questions/application/daily_question_detail_provider.dart';
import 'package:vinscent/features/questions/data/daily_question_detail_snapshot.dart';
import 'package:vinscent/features/recordings/application/couple_recording_overview_controller.dart';
import 'package:vinscent/features/recordings/application/recording_capture_controller.dart';
import 'package:vinscent/features/recordings/data/couple_recording.dart';
import 'package:vinscent/features/recordings/presentation/widgets/character_recording_control.dart';
import 'package:vinscent/features/safety/data/safety_report.dart';
import 'package:vinscent/features/safety/data/safety_report_repository.dart';
import 'package:vinscent/features/story_loops/data/story_loop_card_preview.dart';
import 'package:vinscent/features/story_loops/data/story_loop_card_detail.dart';
import 'package:vinscent/features/story_loops/data/story_card_read_receipt_repository.dart';
import 'package:vinscent/features/story_loops/data/story_card_scene.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/data/story_loop_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_month_summary_day.dart';
import 'package:vinscent/features/story_loops/data/story_loop_question_summary.dart';
import 'package:vinscent/features/story_loops/data/story_loop_read_repository.dart';
import 'package:vinscent/features/story_loops/data/story_loop_status.dart';
import 'package:vinscent/features/story_loops/data/today_story_loop_summary.dart';
import 'package:vinscent/features/story_loops/application/today_story_card_stacks_provider.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_item.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_preview.dart';
import 'package:vinscent/features/story_loops/data/today_story_card_stacks.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';

import '../../../support/couple_fixtures.dart';
import '../../../support/controlled_image_client.dart';
import '../../../support/story_loop_fixtures.dart';
import '../../../support/text_finders.dart';

const _storyAddButtonKey = Key('home-story-add-button');
const _storyAddForegroundKey = Key('home-story-add-foreground');
const _storyAddHaloKey = Key('home-story-add-halo');
const _questionBubbleKey = Key('home-question-speech-bubble');
const _questionActionKey = Key('home-question-action');
const _questionForegroundKey = Key('home-question-foreground');
const _storyLineKey = Key('home-story-line');
const _storyClotheslineKey = Key('home-story-clothesline');
const _storyDetailOverlayKey = Key('story-card-stack-overlay');
const _storyDetailCloseButtonKey = Key('story-card-stack-close');
const _storyDetailMenuKey = Key('story-card-stack-menu');
const _storyDetailDismissTranslationKey = Key(
  'story-card-stack-dismiss-translation',
);
const _aiFeedbackText = 'AI feedback for both answers';
const _storyLabel = '\uc624\ub298\uc758 \uc2a4\ud1a0\ub9ac';
const _storyCreateAction = '\uce74\ub4dc \uc791\uc131';
const _storyEditAction = '\uce74\ub4dc \uc218\uc815';
const _storyQuestionAction = '\uc624\ub298 \uc9c8\ubb38 \ubcf4\uae30';
const _storyAnswerAction = '\ub2f5\ubcc0 \ub0a8\uae30\uae30';
const _storyEmptyMessage =
    '\uc624\ub298 \uc2a4\ud1a0\ub9ac \uce74\ub4dc\ub97c \uc544\uc9c1 \uc544\ubb34\ub3c4 \uc62c\ub9ac\uc9c0 \uc54a\uc558\uc5b4\uc694.';
const _storyLoadingMessage =
    '\uc624\ub298 \uc2a4\ud1a0\ub9ac\ub97c \ubd88\ub7ec\uc624\uace0 \uc788\uc5b4\uc694.';
const _storyLoadError =
    '\uc624\ub298 \uc2a4\ud1a0\ub9ac\ub97c \ubd88\ub7ec\uc624\uc9c0 \ubabb\ud588\uc5b4\uc694.';
const _storyGenerating = '\uc9c8\ubb38 \uc0dd\uc131 \uc911';
const _storyPartnerAnswered =
    '\uc0c1\ub300\ubc29\uc740 \ub2f5\ubcc0\uc744 \ub0a8\uacbc\uc5b4\uc694.';
const _storyWaitingAnswer =
    '\uc0c1\ub300\ubc29\uc758 \ub2f5\ubcc0\uc744 \uae30\ub2e4\ub9ac\uace0 \uc788\uc5b4\uc694.';
const _storyAiPlaceholder =
    'AI \ud55c \uc904 \ud3c9\uc774 \uc5ec\uae30\uc5d0 \ud45c\uc2dc\ub420 \uc608\uc815\uc774\uc5d0\uc694.';
const _characterSetupPrompt = '우리 둘 만의 캐릭터를 그려주세요!';
const _aiProcessingPrompt = '둘이 남긴 답을 읽고 있어. 잠깐만 기다려줘!';
const _questionPreparingPrompt = '둘에게 어울릴 질문을 고르고 있어!';

Key _storyThumbnailKey(String cardId) => Key('home-story-card-$cardId');
Key _storyBorderKey(String cardId) => Key('home-story-card-$cardId-border');
Key _storyStackLayerKey(String cardId, int depth) =>
    Key('home-story-card-$cardId-stack-layer-$depth');
Key _storyDetailCardKey(String cardId) => Key('story-card-stack-$cardId');
Key _storyActionSheetKey(String cardId) =>
    Key('story-card-action-sheet-$cardId');

void main() {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .implicitView!;
    view.devicePixelRatio = 1;
    view.physicalSize = const Size(390, 844);
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .implicitView!;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  testWidgets('카드 로딩 완료와 회전은 공유 공간 상태를 교체하지 않는다', (tester) async {
    final repository = _PendingStoryLoopReadRepository();
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      storyLoopRepository: repository,
      recordingOverview: _emptyRecordingOverview,
      stubCapture: true,
      settle: false,
    );
    await tester.pump();
    final layer = find.byType(HomeRecordingArtworkLayer);
    final state = tester.state(layer);
    repository.pending.complete(_emptyTodaySummary(coupleDate: _today));
    await tester.pumpAndSettle();
    expect(tester.state(layer), same(state));
    for (final size in [
      const Size(1240, 790),
      const Size(800, 720),
      const Size(390, 844),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.state(layer), same(state));
      expect(
        tester.getSize(find.byKey(const Key('home-shared-scene-canvas'))),
        const Size.square(HomeSharedRecordingScene.referenceExtent),
      );
      expect(tester.takeException(), isNull);
    }
  });

  for (final type in StoryCardType.values) {
    testWidgets('짧은 홈에서도 $type 카드 안에 추가 버튼과 원래 비율을 유지한다', (tester) async {
      tester.view.physicalSize = const Size(560, 600);
      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        stubCapture: true,
        todaySummary: _summaryWithoutQuestion(
          coupleDate: _today,
          loopStatus: StoryLoopStatus.cardOnlyCompleted,
          cardCount: 1,
          canEditStory: true,
          canAnswerQuestion: false,
          storyEditLocked: false,
          cards: [
            samplePreviewCard(
              authorUserId: _profile.id,
              cardType: type,
              layoutVersion: storyCardCurrentLayoutVersion,
            ),
          ],
        ),
      );
      final card = tester.getRect(find.byKey(_storyThumbnailKey('card-1')));
      final add = tester.getRect(find.byKey(_storyAddButtonKey));
      expect(card.width / card.height, closeTo(type.canvasAspectRatio, .001));
      expect(add.left, greaterThanOrEqualTo(card.left));
      expect(add.right, lessThanOrEqualTo(card.right));
      expect(add.bottom, lessThanOrEqualTo(card.bottom));
      expect(add.width, greaterThanOrEqualTo(44));
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('가로 홈은 중앙 캐릭터 양옆에 카드를 두고 내 카드 안에 추가 동작을 둔다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1240, 790);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      stubCapture: true,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: StoryLoopStatus.cardOnlyCompleted,
        cardCount: 2,
        canEditStory: true,
        canAnswerQuestion: false,
        storyEditLocked: false,
        cards: [
          samplePreviewCard(id: 'mine', authorUserId: _profile.id),
          samplePreviewCard(id: 'partner', authorUserId: 'partner-id'),
        ],
      ),
    );
    final character = tester.getRect(find.byType(CharacterRecordingControl));
    final mine = tester.getRect(find.byKey(_storyThumbnailKey('mine')));
    final partner = tester.getRect(find.byKey(_storyThumbnailKey('partner')));
    final add = tester.getRect(find.byKey(_storyAddButtonKey));
    expect(character.center.dx, closeTo(620, 1));
    expect(mine.right, lessThan(character.left));
    expect(partner.left, greaterThan(character.right));
    expect(mine.top, closeTo(partner.top, 1));
    expect(add.left, greaterThanOrEqualTo(mine.left));
    expect(add.right, lessThanOrEqualTo(mine.right));
    expect(add.bottom, lessThanOrEqualTo(mine.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('집게는 사진과 함께 들어오며 복귀 후에는 모션을 반복하지 않는다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    final bytes = (await tester.runAsync(testImageBytes))!;
    final gate = Completer<HttpClientResponse>();
    final client = ControlledImageClient(gate.future);
    debugNetworkImageHttpClientProvider = () => client;
    addTearDown(() {
      debugNetworkImageHttpClientProvider = null;
      ImageBytesCache.shared.clear();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    final summary = _summaryWithoutQuestion(
      coupleDate: _today,
      loopStatus: StoryLoopStatus.waitingPartnerCard,
      cardCount: 2,
      storyEditLocked: false,
      canEditStory: true,
      canAnswerQuestion: false,
      cards: [
        samplePreviewCard(authorUserId: _profile.id)
            .copyWith(previewUrl: 'https://audit.invalid/home-pin.png'),
        samplePreviewCard(
          id: 'card-2',
          authorUserId: 'partner-id',
        ).copyWith(previewUrl: 'https://audit.invalid/home-pin-right.png'),
      ],
    );
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: summary,
      recordingOverview: _emptyRecordingOverview,
      showHome: visible,
      stubCapture: true,
      settle: false,
    );
    final pin = find.byKey(const Key('home-story-card-card-1-clothespin'));
    final border = find.byKey(_storyBorderKey('card-1'));
    final lineRect = tester.getRect(find.byKey(_storyClotheslineKey));
    expect(pin, findsNothing);
    expect(border, findsNothing);
    await tester.runAsync(() async {
      final ready = Future.wait(
        tester
            .widgetList<Image>(find.byType(Image))
            .map((image) => waitForImageFrame(image.image)),
      );
      gate.complete(ImageBytesResponse(bytes));
      await ready;
    });
    await tester.pump();
    final slide = find.descendant(
      of: find.byKey(_storyThumbnailKey('card-1')),
      matching: find.byType(SlideTransition),
    );
    expect(
      tester.widget<SlideTransition>(slide).position.value.dx,
      lessThan(0),
    );
    final rightSlide = find.descendant(
      of: find.byKey(_storyThumbnailKey('card-2')),
      matching: find.byType(SlideTransition),
    );
    expect(
      tester.widget<SlideTransition>(rightSlide).position.value.dx,
      greaterThan(0),
    );
    final rightPin = find.byKey(const Key('home-story-card-card-2-clothespin'));
    final rightBorder = find.byKey(_storyBorderKey('card-2'));
    final rightPinOffset =
        tester.getTopLeft(rightPin) - tester.getTopLeft(rightBorder);
    expect(pin, findsOneWidget);
    final pinOffset = tester.getTopLeft(pin) - tester.getTopLeft(border);
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getTopLeft(rightPin) - tester.getTopLeft(rightBorder),
      offsetMoreOrLessEquals(rightPinOffset, epsilon: .01),
    );
    expect(
      tester.getTopLeft(pin) - tester.getTopLeft(border),
      offsetMoreOrLessEquals(pinOffset, epsilon: .01),
    );
    expect(tester.getRect(find.byKey(_storyClotheslineKey)), lineRect);
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.widget<SlideTransition>(slide).position.value, Offset.zero);
    visible.value = false;
    await tester.pump();
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(780, 1688);
    visible.value = true;
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    await tester.runAsync(
      () => Future.wait(
        tester
            .widgetList<Image>(find.byType(Image))
            .map((image) => waitForImageFrame(image.image)),
      ),
    );
    await tester.pump();
    expect(tester.widget<SlideTransition>(slide).position.value, Offset.zero);
    expect(
      tester.widget<SlideTransition>(rightSlide).position.value,
      Offset.zero,
    );
    expect(
      tester.getTopLeft(pin) - tester.getTopLeft(border),
      offsetMoreOrLessEquals(pinOffset, epsilon: .01),
    );
    expect(client.requests, hasLength(2));
    debugNetworkImageHttpClientProvider = null;
    ImageBytesCache.shared.clear();
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  testWidgets(
    '\ube48 \uc2a4\ud1a0\ub9ac\ub294 \uc124\uba85 \ub300\uc2e0 \uc791\uc740 \ucd94\uac00 \ubc84\ud2bc\uc744 \ubcf4\uc5ec\uc900\ub2e4',
    (tester) async {
      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        todaySummary: _emptyTodaySummary(coupleDate: _today),
      );

      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .maxScrollExtent,
        0,
      );
      expect(find.byKey(_storyLineKey), findsOneWidget);
      expect(find.byKey(_storyClotheslineKey), findsOneWidget);
      expect(find.byKey(_storyAddButtonKey), findsOneWidget);
      expect(find.byKey(_storyAddForegroundKey), findsOneWidget);
      final addPin = find.byKey(const Key('home-story-add-clothespin'));
      expect(addPin, findsOneWidget);
      expect(
        tester.getCenter(addPin).dx,
        closeTo(tester.getCenter(find.byKey(_storyAddButtonKey)).dx, 0.1),
      );
      expect(
        tester.getBottomRight(addPin).dy,
        greaterThan(tester.getTopLeft(find.byKey(_storyAddButtonKey)).dy),
      );
      expect(
        tester.getSize(find.byKey(_storyAddButtonKey)),
        const Size.square(56),
      );
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      final addButton = tester.widget<IconButton>(
        find.byKey(_storyAddButtonKey),
      );
      expect(
        addButton.style?.backgroundColor?.resolve({}),
        AppColors.actionPrimary,
      );
      expect(
        addButton.style?.foregroundColor?.resolve({}),
        AppColors.textInverse,
      );
      expect(
        tester.getCenter(find.byKey(_storyAddButtonKey)).dx,
        lessThan(tester.getCenter(find.byType(HomeScreen)).dx),
      );
      expect(find.text(_storyLabel), findsNothing);
      expect(find.text(_storyEmptyMessage), findsNothing);
      expect(find.text(_storyCreateAction), findsNothing);
      expect(
        findTextIgnoringWordJoiners(HomeGuide.card.message),
        findsOneWidget,
      );
      expect(find.byType(CharacterSpeechMessage), findsOneWidget);
      expect(find.byType(CharacterSpeechBubble), findsNothing);
      expect(find.byType(CoupleCharacterAvatar), findsOneWidget);
      expect(
        tester.getSize(find.byKey(CharacterRecordingControl.controlKey)),
        const Size.square(250),
      );
    },
  );

  testWidgets('빈 상태 추가 버튼은 내 카드와 같은 왼쪽 슬롯을 사용한다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
    );
    final emptyAddButtonCenter = tester.getCenter(
      find.byKey(_storyAddButtonKey),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _todaySummaryWithMyCard(),
    );
    final myCardCenter = tester.getCenter(
      find.byKey(_storyThumbnailKey('card-1')),
    );

    expect(emptyAddButtonCenter.dx, closeTo(myCardCenter.dx, 3));
  });

  testWidgets('카드 안내 말풍선을 누르면 카드 작성 화면을 연다', (tester) async {
    final router = await _pumpRoutedHome(
      tester,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      recordingOverview: _emptyRecordingOverview,
    );

    await tester.tap(findTextIgnoringWordJoiners(HomeGuide.card.message));
    await tester.pumpAndSettle();

    expect(find.text('story editor route'), findsOneWidget);
    expect(router.canPop(), isTrue);
  });

  testWidgets('홈을 오른쪽으로 스와이프하면 카드 작성 화면을 연다', (tester) async {
    final router = await _pumpRoutedHome(
      tester,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      recordingOverview: _emptyRecordingOverview,
    );

    await tester.dragFrom(const Offset(80, 300), const Offset(180, 0));
    await tester.pumpAndSettle();

    expect(find.text('story editor route'), findsOneWidget);
    expect(router.canPop(), isTrue);
    expect(
      GoRouterState.of(tester.element(find.text('story editor route')))
          .uri
          .queryParameters['entry'],
      'home-swipe-right',
    );
  });

  testWidgets('홈을 왼쪽으로 스와이프하면 카드 작성 화면을 열지 않는다', (tester) async {
    final router = await _pumpRoutedHome(
      tester,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      recordingOverview: _emptyRecordingOverview,
    );

    await tester.dragFrom(const Offset(260, 300), const Offset(-180, 0));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/home');
  });

  testWidgets('카드 작성이 불가능하면 홈의 오른쪽 스와이프를 무시한다', (tester) async {
    final router = await _pumpRoutedHome(
      tester,
      couple: archivedReadOnlyCouple(currentDate: _today),
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      recordingOverview: _emptyRecordingOverview,
    );

    await tester.dragFrom(const Offset(80, 300), const Offset(180, 0));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/home');
  });

  testWidgets(
    '\uc9e7\uc740 \ud654\uba74\uc5d0\uc11c\ub3c4 \uc138\ub85c \uc2a4\ud06c\ub864\uacfc \uc624\ubc84\ud50c\ub85c\uc6b0\uac00 \uc5c6\ub2e4',
    (tester) async {
      tester.view.physicalSize = const Size(360, 520);

      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        todaySummary: _emptyTodaySummary(coupleDate: _today),
      );

      expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .maxScrollExtent,
        0,
      );
      expect(find.byKey(_storyAddButtonKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('기본 캐릭터를 누르면 캐릭터 설정 화면을 연다', (tester) async {
    final router = await _pumpRoutedHome(
      tester,
      couple: activeCouple(
        currentDate: _today,
        characterSetupStatus: CoupleCharacterSetupStatus.defaultCharacter,
      ),
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      recordingOverview: _emptyRecordingOverview,
    );

    expect(findTextIgnoringWordJoiners(_characterSetupPrompt), findsOneWidget);
    final characterControl = tester.widget<CharacterRecordingControl>(
      find.byType(CharacterRecordingControl),
    );
    expect(characterControl.onPrimaryTap, isNotNull);
    expect(characterControl.isLoading, isFalse);
    expect(characterControl.isPlaybackBusy, isFalse);
    expect(find.bySemanticsLabel('캐릭터 설정'), findsOneWidget);

    await tester.tap(find.byKey(CharacterRecordingControl.controlKey));
    await tester.pumpAndSettle();

    expect(find.text('character settings route'), findsOneWidget);
    expect(router.canPop(), isTrue);
  });

  testWidgets('전날 미답변 질문은 캐릭터와 기능 안내보다 우선한다', (tester) async {
    final carriedQuestion = sampleDailyQuestion(
      assignedDate: _today.subtract(const Duration(days: 1)),
    );

    await _pumpHome(
      tester,
      couple: activeCouple(
        currentDate: _today,
        characterSetupStatus: CoupleCharacterSetupStatus.defaultCharacter,
      ),
      today: _today,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      questionState: AsyncData(
        _questionSnapshot(
          question: carriedQuestion,
          coupleDate: carriedQuestion.assignedDate,
        ),
      ),
      recordingOverview: _emptyRecordingOverview,
    );

    expect(
      findTextIgnoringWordJoiners(carriedQuestion.questionText),
      findsOneWidget,
    );
    expect(findTextIgnoringWordJoiners(_characterSetupPrompt), findsNothing);
    expect(findTextIgnoringWordJoiners(HomeGuide.card.message), findsNothing);
  });

  testWidgets('질문 조회 중에는 카드나 캐릭터 권유를 보이지 않는다', (tester) async {
    await _pumpHome(
      tester,
      couple: activeCouple(
        currentDate: _today,
        characterSetupStatus: CoupleCharacterSetupStatus.defaultCharacter,
      ),
      today: _today,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      questionState: const AsyncLoading<DailyQuestionDetailSnapshot?>(),
      recordingOverview: _emptyRecordingOverview,
      settle: false,
    );

    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(find.byKey(_storyClotheslineKey), findsOneWidget);
    expect(findTextIgnoringWordJoiners(_characterSetupPrompt), findsNothing);
    expect(findTextIgnoringWordJoiners(HomeGuide.card.message), findsNothing);
  });

  testWidgets('질문 조회 실패 시 권유 대신 재시도를 보여준다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      questionState: AsyncError(
        Exception('question lookup failed'),
        StackTrace.empty,
      ),
      recordingOverview: _emptyRecordingOverview,
    );

    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    expect(findTextIgnoringWordJoiners(HomeGuide.card.message), findsNothing);
  });

  testWidgets('질문 갱신 중에는 마지막 미답변 질문을 유지한다', (tester) async {
    final carriedQuestion = sampleDailyQuestion(
      assignedDate: _today.subtract(const Duration(days: 1)),
    );
    final refreshCompleter = Completer<DailyQuestionDetailSnapshot?>();

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: sampleTodaySummary(
        coupleDate: _today,
        question: StoryLoopQuestionSummary(
          question: carriedQuestion,
          myAnswerExists: false,
          partnerAnswerExists: false,
          answerCount: 0,
        ),
      ),
      questionRefreshFuture: refreshCompleter.future,
      recordingOverview: _emptyRecordingOverview,
    );

    final questionFinder = findTextIgnoringWordJoiners(
      carriedQuestion.questionText,
    );
    expect(questionFinder, findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    container.read(_questionRefreshRevisionProvider.notifier).advance();
    await tester.pump();

    expect(questionFinder, findsOneWidget);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });

  testWidgets('답변한 질문의 갱신 중에는 다음 안내를 보류한다', (tester) async {
    final answeredQuestion = sampleDailyQuestion(
      assignedDate: _today.subtract(const Duration(days: 1)),
    );
    final refreshCompleter = Completer<DailyQuestionDetailSnapshot?>();

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: sampleTodaySummary(
        coupleDate: _today,
        question: StoryLoopQuestionSummary(
          question: answeredQuestion,
          myAnswerExists: true,
          partnerAnswerExists: false,
          answerCount: 1,
        ),
      ),
      questionRefreshFuture: refreshCompleter.future,
      recordingOverview: _emptyRecordingOverview,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    container.read(_questionRefreshRevisionProvider.notifier).advance();
    await tester.pump();

    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(find.byKey(_storyClotheslineKey), findsOneWidget);
    expect(findTextIgnoringWordJoiners(HomeGuide.card.message), findsNothing);
  });

  testWidgets('질문을 기다려도 준비된 카드는 표시하고 임시 안내는 보류한다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _todaySummaryWithMyCard(),
      questionState: const AsyncLoading(),
      recordingOverview: _emptyRecordingOverview,
      settle: false,
    );
    expect(find.byKey(_storyClotheslineKey), findsOneWidget);
    expect(find.byKey(_storyThumbnailKey('card-1')), findsOneWidget);
    expect(find.byKey(_questionBubbleKey), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });

  testWidgets('빨랫줄 위치는 최초 로딩과 카드 준비 후 동일하다', (tester) async {
    final repository = _PendingStoryLoopReadRepository();
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      storyLoopRepository: repository,
      settle: false,
    );
    final line = tester.getRect(find.byKey(_storyClotheslineKey));
    repository.pending.complete(_todaySummaryWithMyCard());
    await tester.pumpAndSettle();
    expect(find.byKey(_storyThumbnailKey('card-1')), findsOneWidget);
    expect(tester.getRect(find.byKey(_storyClotheslineKey)), line);
  });

  testWidgets('내 카드를 작성했고 녹음이 없으면 첫 녹음을 안내한다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _todaySummaryWithMyCard(),
      recordingOverview: _emptyRecordingOverview,
    );

    expect(
      tester.widget<HomeGuideRotator>(find.byType(HomeGuideRotator)).guides,
      contains(HomeGuide.recording),
    );
    expect(
      findTextIgnoringWordJoiners(HomeGuide.recording.message),
      findsOneWidget,
    );
    expect(find.byKey(_questionBubbleKey), findsOneWidget);
  });

  testWidgets('서버 공지가 내 작성 위치에 도착하고 확인 후 작성 버튼이 돌아온다', (tester) async {
    final inbox = _LetterInbox();
    addTearDown(inbox.updates.close);
    await _pumpRoutedHome(
      tester,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      inbox: inbox,
    );
    final add = find.byKey(const Key('home-story-add-button'));
    final envelope = find.byKey(const Key('home-letter-open'));
    final initial = tester.getCenter(add);
    final initialPin = tester.getRect(
      find.byKey(const Key('home-story-add-clothespin')),
    );
    inbox.deliver();
    await tester.pumpAndSettle();
    expect(add, findsNothing);
    expect(tester.getCenter(envelope).dx, closeTo(initial.dx, 1));
    final paper = find.byKey(const Key('home-letter-paper'));
    final pin = find.byKey(const Key('home-letter-pin'));
    expect(tester.getRect(pin), initialPin);
    expect(tester.getCenter(paper).dx, closeTo(initialPin.center.dx, .01));
    expect(
      tester.getSize(paper).width,
      closeTo(tester.getSize(envelope).width * .79 * .75, .01),
    );
    final left = tester.getTopLeft(paper);
    final right = tester.getTopRight(paper);
    expect(left.dy, greaterThan(right.dy));
    expect(tester.getSize(paper).aspectRatio, closeTo(1.75, .01));
    final grip = tester
        .renderObject<RenderBox>(paper)
        .globalToLocal(
          tester.getBottomLeft(pin) + Offset(tester.getSize(pin).width / 2, -1),
        );
    final size = tester.getSize(paper);
    expect(grip.dx, inInclusiveRange(size.width * .85, size.width));
    expect(grip.dy, inInclusiveRange(0.0, size.height * .25));
    await tester.tap(envelope);
    await tester.pumpAndSettle();
    expect(find.text('서비스 점검 안내'), findsOneWidget);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(inbox.letters, isEmpty);
    expect(envelope, findsNothing);
    expect(add, findsOneWidget);
  });

  testWidgets('여러 편지 중 확인한 편지만 사라지고 마지막 확인 후 작성 버튼이 돌아온다', (tester) async {
    final inbox = _LetterInbox()..deliver();
    addTearDown(inbox.updates.close);
    await _pumpRoutedHome(
      tester,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      inbox: inbox,
    );
    await tester.pumpAndSettle();
    final envelope = find.byKey(const Key('home-letter-open'));
    await tester.tap(envelope);
    await tester.pumpAndSettle();
    expect(find.text('나중에'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(envelope, findsOneWidget);
    expect(inbox.letters, hasLength(1));
    inbox.deliver(reward: true);
    await tester.pumpAndSettle();
    expect(envelope, findsOneWidget);
    await tester.tap(envelope);
    await tester.pumpAndSettle();
    expect(find.text('도착한 편지'), findsOneWidget);
    await tester.tap(find.text('서비스 점검 안내'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(inbox.letters.single.isReward, isTrue);
    expect(envelope, findsOneWidget);
    await tester.tap(envelope);
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(envelope, findsNothing);
    expect(find.byKey(const Key('home-story-add-button')), findsOneWidget);
  });

  testWidgets('양쪽 카드가 있을 때 보상 편지를 확인하면 내 카드가 다시 보인다', (tester) async {
    final inbox = _LetterInbox();
    addTearDown(inbox.updates.close);
    await _pumpRoutedHome(
      tester,
      todaySummary: _completedTodaySummary(),
      inbox: inbox,
    );
    final partner = find.byKey(const Key('home-story-card-card-2'));
    final original = tester.getRect(partner);
    final myPin = find.byKey(const Key('home-story-card-card-1-clothespin'));
    final originalPin = tester.getRect(myPin);
    inbox.deliver(reward: true);
    await tester.pumpAndSettle();
    final envelope = find.byKey(const Key('home-letter-open'));
    expect(tester.getRect(partner), original);
    expect(tester.getCenter(envelope).dx, lessThan(original.left));
    expect(myPin, findsNothing);
    expect(
      tester.getRect(find.byKey(const Key('home-letter-pin'))),
      originalPin,
    );
    await tester.tap(envelope);
    await tester.pumpAndSettle();
    expect(find.text('보관함 보기'), findsNothing);
    expect(find.text('나중에'), findsNothing);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(envelope, findsNothing);
    expect(tester.getRect(myPin), originalPin);
    expect(tester.getRect(partner), original);
  });

  testWidgets('열린 슬롯이 없으면 현재 녹음의 보관을 권하지 않는다', (tester) async {
    await _pumpRoutedHome(
      tester,
      todaySummary: _todaySummaryWithMyCard(),
      recordingOverview: CoupleRecordingOverview(
        slotLimit: 0,
        currentRecording: _recordingOverviewWithCurrentAudio().currentRecording,
        savedSlots: const [],
      ),
    );
    expect(
      findTextIgnoringWordJoiners(HomeGuide.recordingLibrary.message),
      findsNothing,
    );
  });

  testWidgets('현재 녹음이 있으면 보관함 사용을 안내하고 이동한다', (tester) async {
    final router = await _pumpRoutedHome(
      tester,
      todaySummary: _todaySummaryWithMyCard(),
      recordingOverview: _recordingOverviewWithCurrentAudio(),
    );

    expect(
      findTextIgnoringWordJoiners(HomeGuide.recording.message),
      findsNothing,
    );
    expect(
      findTextIgnoringWordJoiners(HomeGuide.recordingLibrary.message),
      findsOneWidget,
    );

    await tester.tap(
      findTextIgnoringWordJoiners(HomeGuide.recordingLibrary.message),
    );
    await tester.pumpAndSettle();

    expect(find.text('recording library route'), findsOneWidget);
    expect(router.canPop(), isTrue);
  });

  testWidgets('녹음 보관함이 홈을 가린 동안 화면 크기가 바뀌어도 전경 UI를 복원한다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);

    final router = await _pumpRoutedHome(
      tester,
      todaySummary: _emptyTodaySummary(coupleDate: _today),
      recordingOverview: _recordingOverviewWithCurrentAudio(),
    );

    expect(find.byKey(_storyAddButtonKey), findsOneWidget);
    expect(find.byKey(_questionBubbleKey), findsOneWidget);

    final recordingRoute = router.push<void>('/home/recordings');
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(400, 620);
    await tester.pump();
    tester.view.physicalSize = const Size(400, 800);
    await tester.pump();

    router.pop();
    await tester.pumpAndSettle();
    await recordingRoute;

    expect(tester.takeException(), isNull);
    expect(find.byKey(_storyAddButtonKey), findsOneWidget);
    expect(find.byKey(_questionBubbleKey), findsOneWidget);
  });

  testWidgets('AI 동의 안내를 누르면 AI 탭으로 이동한다', (tester) async {
    final router = await _pumpRoutedHome(
      tester,
      todaySummary: _todaySummaryWithMyCard(),
      recordingOverview: _recordingOverviewWithSavedSlot(),
      aiDashboard: _aiDashboard(myConsent: AiConsentStatus.revoked),
    );

    expect(
      findTextIgnoringWordJoiners(HomeGuide.aiConsent.message),
      findsOneWidget,
    );

    await tester.tap(findTextIgnoringWordJoiners(HomeGuide.aiConsent.message));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/ai');
  });

  testWidgets(
    '\uc9c8\ubb38\uc774 \uc0dd\uc131\ub418\uc5b4\ub3c4 \ub450 \uce74\ub4dc \ubb36\uc74c\uc740 \ud45c\uc900 \ud06c\uae30\ub97c \uc720\uc9c0\ud55c\ub2e4',
    (tester) async {
      tester.view.physicalSize = const Size(360, 592);

      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        recordingOverview: _emptyRecordingOverview,
        todaySummary: sampleTodaySummary(
          coupleDate: _today,
          cards: [
            samplePreviewCard(
              id: 'card-2',
              authorUserId: 'partner-id',
              previewPath: 'previews/card-2.png',
              submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
            ),
            samplePreviewCard(
              authorUserId: _profile.id,
              submittedAt: DateTime.parse('2026-05-31T09:10:00Z'),
            ),
          ],
          question: StoryLoopQuestionSummary(
            question: _dailyQuestion,
            myAnswerExists: false,
            partnerAnswerExists: false,
            answerCount: 0,
          ),
        ),
      );

      expect(
        findTextIgnoringWordJoiners(_dailyQuestion.questionText),
        findsOneWidget,
      );
      expect(
        findTextIgnoringWordJoiners(HomeGuide.recording.message),
        findsNothing,
      );
      final questionBubble = find.byKey(_questionBubbleKey);
      final questionAction = find.byKey(_questionActionKey);
      final characterControl = find.byKey(CharacterRecordingControl.controlKey);
      expect(questionBubble, findsOneWidget);
      expect(
        find.byKey(const Key('ai-generated-content-indicator')),
        findsNothing,
      );
      expect(questionAction, findsOneWidget);
      expect(find.byKey(_questionForegroundKey), findsOneWidget);
      expect(
        find.descendant(of: questionBubble, matching: find.byType(CustomPaint)),
        findsNothing,
      );
      expect(tester.getSize(questionAction), tester.getSize(questionBubble));
      expect(
        tester.getTopLeft(characterControl).dy -
            tester.getBottomLeft(questionBubble).dy,
        closeTo(8, 0.1),
      );
      final questionText = tester.widget<Text>(
        findTextIgnoringWordJoiners(_dailyQuestion.questionText),
      );
      expect(questionText.style?.fontSize, 16);
      final myCard = find.byKey(_storyThumbnailKey('card-1'));
      final partnerCard = find.byKey(_storyThumbnailKey('card-2'));
      final addButton = find.byKey(_storyAddButtonKey);
      expect(find.byKey(_storyLineKey), findsOneWidget);
      expect(find.byKey(_storyClotheslineKey), findsOneWidget);
      expect(myCard, findsOneWidget);
      expect(partnerCard, findsOneWidget);
      expect(tester.getSize(myCard), tester.getSize(partnerCard));
      expect(
        tester.getSize(myCard).aspectRatio,
        closeTo(storyCardCanvasAspectRatio, 0.01),
      );
      expect(tester.getSize(myCard).width, closeTo(147, 0.1));
      final addHalo = find.byKey(_storyAddHaloKey);
      expect(addHalo, findsOneWidget);
      expect(tester.getSize(addButton), const Size.square(44));
      expect(tester.getSize(addHalo), const Size.square(44));
      expect(tester.getRect(myCard).overlaps(tester.getRect(addHalo)), isTrue);
      expect(
        tester.getCenter(addHalo),
        offsetMoreOrLessEquals(tester.getCenter(addButton), epsilon: 0.1),
      );
      expect(
        tester.getTopRight(addHalo).dx,
        lessThanOrEqualTo(tester.getTopRight(myCard).dx),
      );
      expect(
        tester.getBottomRight(addHalo).dy,
        lessThanOrEqualTo(tester.getBottomRight(myCard).dy),
      );
      expect(
        (tester.getSize(addHalo).width - tester.getSize(addButton).width) / 2,
        closeTo(0, 0.1),
      );
      final addButtonWidget = tester.widget<IconButton>(addButton);
      expect(
        addButtonWidget.style?.backgroundColor?.resolve({}),
        AppColors.white,
      );
      expect(
        addButtonWidget.style?.foregroundColor?.resolve({}),
        AppColors.textPrimary,
      );
      final addIcon = find.descendant(
        of: addButton,
        matching: find.byIcon(Icons.add_rounded),
      );
      expect(
        tester.getCenter(addIcon),
        offsetMoreOrLessEquals(tester.getCenter(addButton), epsilon: 0.1),
      );
      expect(
        tester.getTopLeft(myCard).dx,
        lessThan(tester.getTopLeft(partnerCard).dx),
      );
      expect(
        tester.getTopRight(myCard).dx,
        lessThan(tester.getTopLeft(partnerCard).dx),
      );
      expect(
        (tester.getTopLeft(myCard).dy - tester.getTopLeft(partnerCard).dy)
            .abs(),
        lessThan(5),
      );
      expect(
        tester.getBottomLeft(myCard).dy,
        lessThan(
          tester
              .getTopLeft(
                findTextIgnoringWordJoiners(_dailyQuestion.questionText),
              )
              .dy,
        ),
      );
      final cardToBubbleGap =
          tester.getTopLeft(questionBubble).dy -
          tester.getBottomLeft(myCard).dy;
      final bubbleToCharacterGap =
          tester.getTopLeft(characterControl).dy -
          tester.getBottomLeft(questionBubble).dy;
      expect(bubbleToCharacterGap, lessThan(cardToBubbleGap));
      expect(find.byKey(_storyAddButtonKey), findsOneWidget);
      expect(find.text(_storyLabel), findsNothing);
      expect(find.text(_storyAnswerAction), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('marks an AI-generated daily question on home', (tester) async {
    final aiQuestion = sampleDailyQuestion(
      assignedDate: _today,
      questionSource: QuestionSource.ai,
    );

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      recordingOverview: _emptyRecordingOverview,
      todaySummary: sampleTodaySummary(
        coupleDate: _today,
        cards: [
          samplePreviewCard(authorUserId: _profile.id),
          samplePreviewCard(
            id: 'card-2',
            authorUserId: 'partner-id',
            previewPath: 'previews/card-2.png',
          ),
        ],
        question: StoryLoopQuestionSummary(
          question: aiQuestion,
          myAnswerExists: false,
          partnerAnswerExists: false,
          answerCount: 0,
        ),
      ),
    );

    expect(
      findTextIgnoringWordJoiners(aiQuestion.questionText),
      findsOneWidget,
    );
    final questionText = findTextIgnoringWordJoiners(aiQuestion.questionText);
    final generatedIndicator = find.byKey(
      const Key('ai-generated-content-indicator'),
    );
    final generatedBadge = find.byKey(const Key('ai-generated-content-badge'));
    expect(generatedIndicator, findsOneWidget);

    final generatedContentRect = tester.getRect(find.byKey(_questionBubbleKey));
    final generatedGroup = tester.getRect(
      find.descendant(
        of: find.byKey(_questionBubbleKey),
        matching: find.byType(AiGeneratedContent),
      ),
    );
    expect(
      generatedGroup.center.dx,
      closeTo(generatedContentRect.center.dx, 0.01),
    );
    final questionTextRect = tester.getRect(questionText);
    final generatedBadgeRect = tester.getRect(generatedBadge);
    expect(questionTextRect.top - generatedBadgeRect.bottom, closeTo(8, 0.01));
    expect(generatedBadgeRect.left, questionTextRect.left);
    expect(
      generatedBadgeRect.center.dx,
      lessThanOrEqualTo(generatedContentRect.right),
    );
    expect(
      generatedBadgeRect.right,
      lessThanOrEqualTo(generatedContentRect.right),
    );
    expect(
      generatedBadgeRect.bottom,
      lessThanOrEqualTo(generatedContentRect.bottom),
    );
  });

  testWidgets(
    'keeps AI speech attached to the character across system text sizes',
    (tester) async {
      final aiQuestion = sampleDailyQuestion(
        assignedDate: _today,
        questionSource: QuestionSource.ai,
      );

      for (final scale in [0.8, 2.0]) {
        await _pumpHome(
          tester,
          couple: _activeCouple,
          today: _today,
          textScaler: TextScaler.linear(scale),
          recordingOverview: _emptyRecordingOverview,
          todaySummary: sampleTodaySummary(
            coupleDate: _today,
            cards: [
              samplePreviewCard(authorUserId: _profile.id),
              samplePreviewCard(
                id: 'card-2',
                authorUserId: 'partner-id',
                previewPath: 'previews/card-2.png',
              ),
            ],
            question: StoryLoopQuestionSummary(
              question: aiQuestion,
              myAnswerExists: false,
              partnerAnswerExists: false,
              answerCount: 0,
            ),
          ),
        );

        final speech = find.byKey(_questionBubbleKey);
        final indicator = find.byKey(
          const Key('ai-generated-content-indicator'),
        );
        final character = find.byKey(CharacterRecordingControl.controlKey);
        final speechRect = tester.getRect(speech);
        final indicatorRect = tester.getRect(indicator);

        expect(
          tester.getTopLeft(character).dy - speechRect.bottom,
          closeTo(8, 0.1),
          reason: 'text scale $scale should not create a detached footer',
        );
        expect(
          indicatorRect.center.dy,
          inInclusiveRange(speechRect.top, speechRect.bottom),
          reason: 'text scale $scale should keep the AI mark with the speech',
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('reports an AI-generated daily question on home', (tester) async {
    final safetyRepository = _FakeSafetyReportRepository();
    final aiQuestion = sampleDailyQuestion(
      assignedDate: _today,
      questionSource: QuestionSource.ai,
    );

    await _pumpRoutedHome(
      tester,
      todaySummary: sampleTodaySummary(
        coupleDate: _today,
        cards: [
          samplePreviewCard(authorUserId: _profile.id),
          samplePreviewCard(
            id: 'card-2',
            authorUserId: 'partner-id',
            previewPath: 'previews/card-2.png',
          ),
        ],
        question: StoryLoopQuestionSummary(
          question: aiQuestion,
          myAnswerExists: false,
          partnerAnswerExists: false,
          answerCount: 0,
        ),
      ),
      recordingOverview: _emptyRecordingOverview,
      safetyReportRepository: safetyRepository,
    );

    await _submitVisibleAiReport(tester);

    expect(
      safetyRepository.requests.single.target,
      SafetyReportTarget(
        type: SafetyReportTargetType.aiQuestion,
        id: aiQuestion.dailyQuestionId,
      ),
    );
  });

  testWidgets(
    '\uc9c8\ubb38 \uc0dd\uc131 \uc804 \ub0b4 \uce74\ub4dc\ub294 \uc218\uc815 \ud654\uba74\uc744 \uc5f0\ub2e4',
    (tester) async {
      final router = await _pumpRoutedHome(
        tester,
        todaySummary: _summaryWithoutQuestion(
          coupleDate: _today,
          loopStatus: StoryLoopStatus.waitingPartnerCard,
          cardCount: 1,
          storyEditLocked: false,
          canEditStory: true,
          canAnswerQuestion: false,
          cards: [samplePreviewCard(authorUserId: _profile.id)],
        ),
      );

      await tester.tap(find.byKey(_storyThumbnailKey('card-1')));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);
      expect(find.byKey(_storyDetailCardKey('card-1')), findsOneWidget);
    },
  );

  testWidgets(
    '\uc9c8\ubb38 \uc0dd\uc131 \uc804 \uc0c1\ub300 \uce74\ub4dc\ub294 \uc0c1\uc138 \uc624\ubc84\ub808\uc774\ub97c \uc5f0\ub2e4',
    (tester) async {
      final router = await _pumpRoutedHome(
        tester,
        todaySummary: _summaryWithoutQuestion(
          coupleDate: _today,
          loopStatus: StoryLoopStatus.waitingPartnerCard,
          cardCount: 1,
          storyEditLocked: false,
          canEditStory: true,
          canAnswerQuestion: false,
          cards: [samplePreviewCard(authorUserId: 'partner-id')],
        ),
      );

      await tester.tap(find.byKey(_storyThumbnailKey('card-1')));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);
      expect(find.byKey(_storyDetailCardKey('card-1')), findsOneWidget);
    },
  );

  testWidgets(
    '\uc9c8\ubb38 \uc0dd\uc131 \ud6c4 \uce74\ub4dc\uc640 \uc9c8\ubb38\uc758 \uc120\ud0dd \ub3d9\uc791\uc744 \ubd84\ub9ac\ud55c\ub2e4',
    (tester) async {
      final router = await _pumpRoutedHome(
        tester,
        todaySummary: sampleTodaySummary(
          coupleDate: _today,
          cards: [
            samplePreviewCard(authorUserId: _profile.id),
            samplePreviewCard(
              id: 'card-2',
              authorUserId: 'partner-id',
              previewPath: 'previews/card-2.png',
            ),
          ],
          question: StoryLoopQuestionSummary(
            question: _dailyQuestion,
            myAnswerExists: false,
            partnerAnswerExists: false,
            answerCount: 0,
          ),
        ),
      );

      await tester.tap(find.byKey(_storyThumbnailKey('card-1')));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);

      await tester.tap(find.byKey(_storyDetailCloseButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(
        findTextIgnoringWordJoiners(_dailyQuestion.questionText),
      );
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        '/home/question/edit',
      );
      expect(find.text('question edit route'), findsOneWidget);
    },
  );

  testWidgets('질문과 상대 카드가 생겨도 홈 카드 크기를 일정하게 유지한다', (tester) async {
    tester.view.physicalSize = const Size(360, 592);

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: null,
        cardCount: 1,
        storyEditLocked: false,
        canEditStory: true,
        canAnswerQuestion: false,
        cards: [samplePreviewCard(authorUserId: _profile.id)],
      ),
    );
    final singleCardWidth = tester
        .getSize(find.byKey(_storyThumbnailKey('card-1')))
        .width;

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: sampleTodaySummary(
        coupleDate: _today,
        cards: [
          samplePreviewCard(authorUserId: _profile.id),
          samplePreviewCard(
            id: 'card-2',
            authorUserId: 'partner-id',
            previewPath: 'previews/card-2.png',
          ),
        ],
        question: StoryLoopQuestionSummary(
          question: _dailyQuestion,
          myAnswerExists: false,
          partnerAnswerExists: false,
          answerCount: 0,
        ),
      ),
    );

    final myCard = find.byKey(_storyThumbnailKey('card-1'));
    final partnerCard = find.byKey(_storyThumbnailKey('card-2'));
    expect(find.byKey(_storyLineKey), findsOneWidget);
    expect(find.byKey(_storyClotheslineKey), findsOneWidget);
    expect(tester.getSize(myCard).width, closeTo(singleCardWidth, 0.1));
    expect(tester.getSize(partnerCard).width, closeTo(singleCardWidth, 0.1));
    expect(singleCardWidth, inInclusiveRange(140, 155));
    expect(
      tester.getCenter(myCard).dx,
      lessThan(tester.getCenter(partnerCard).dx),
    );
    expect(
      findTextIgnoringWordJoiners(_dailyQuestion.questionText),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows published AI feedback after both answers on home', (
    tester,
  ) async {
    final router = await _pumpRoutedHome(
      tester,
      todaySummary: _completedTodaySummary(),
      aiFeedbacks: {
        _dailyQuestion.dailyQuestionId: AiQuestionFeedback(
          dailyQuestionId: _dailyQuestion.dailyQuestionId,
          feedbackText: _aiFeedbackText,
          publishedAt: DateTime.utc(2026, 5, 31, 12),
        ),
      },
    );

    expect(
      findTextIgnoringWordJoiners(_dailyQuestion.questionText),
      findsNothing,
    );
    expect(findTextIgnoringWordJoiners(_aiFeedbackText), findsOneWidget);
    expect(find.byKey(_questionBubbleKey), findsOneWidget);
    expect(
      find.byKey(const Key('ai-generated-content-indicator')),
      findsOneWidget,
    );

    await tester.tap(findTextIgnoringWordJoiners(_aiFeedbackText));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/home/question');
  });

  testWidgets('reports published AI feedback from home', (tester) async {
    final safetyRepository = _FakeSafetyReportRepository();
    await _pumpRoutedHome(
      tester,
      todaySummary: _completedTodaySummary(),
      safetyReportRepository: safetyRepository,
      aiFeedbacks: {
        _dailyQuestion.dailyQuestionId: AiQuestionFeedback(
          dailyQuestionId: _dailyQuestion.dailyQuestionId,
          feedbackText: _aiFeedbackText,
          publishedAt: DateTime.utc(2026, 5, 31, 12),
        ),
      },
    );

    await _submitVisibleAiReport(tester);

    expect(
      safetyRepository.requests.single.target,
      SafetyReportTarget(
        type: SafetyReportTargetType.aiFeedback,
        id: _dailyQuestion.dailyQuestionId,
      ),
    );
  });

  testWidgets('briefly announces that completed answers are being read', (
    tester,
  ) async {
    final impressionStore = _FakeHomeFeedbackImpressionStore();
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _completedTodaySummary(),
      processingAiFeedbackIds: {_dailyQuestion.dailyQuestionId},
      feedbackImpressionStore: impressionStore,
      settle: false,
    );
    await tester.pump();

    expect(findTextIgnoringWordJoiners(_aiProcessingPrompt), findsOneWidget);
    expect(
      find.byKey(const Key('ai-generated-content-indicator')),
      findsNothing,
    );
    expect(
      impressionStore.lastShownByUser[_profile.id],
      '${_dailyQuestion.dailyQuestionId}:processing',
    );

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(TransientHomeFeedbackPresenter.fadeDuration);

    expect(findTextIgnoringWordJoiners(_aiProcessingPrompt), findsNothing);
  });

  testWidgets('removes published feedback after its temporary display', (
    tester,
  ) async {
    final impressionStore = _FakeHomeFeedbackImpressionStore();
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _completedTodaySummary(),
      feedbackImpressionStore: impressionStore,
      aiFeedbacks: {
        _dailyQuestion.dailyQuestionId: AiQuestionFeedback(
          dailyQuestionId: _dailyQuestion.dailyQuestionId,
          feedbackText: _aiFeedbackText,
          publishedAt: DateTime.utc(2026, 5, 31, 12),
        ),
      },
    );

    expect(findTextIgnoringWordJoiners(_aiFeedbackText), findsOneWidget);
    expect(
      impressionStore.lastShownByUser[_profile.id],
      _dailyQuestion.dailyQuestionId,
    );

    await tester.pump(const Duration(seconds: 8));
    await tester.pump(const Duration(milliseconds: 240));

    expect(findTextIgnoringWordJoiners(_aiFeedbackText), findsNothing);
    expect(find.byKey(_questionBubbleKey), findsNothing);
  });

  testWidgets('does not repeat feedback already shown to the user', (
    tester,
  ) async {
    final impressionStore = _FakeHomeFeedbackImpressionStore(
      lastShownByUser: {_profile.id: _dailyQuestion.dailyQuestionId},
    );

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _completedTodaySummary(),
      feedbackImpressionStore: impressionStore,
      aiFeedbacks: {
        _dailyQuestion.dailyQuestionId: AiQuestionFeedback(
          dailyQuestionId: _dailyQuestion.dailyQuestionId,
          feedbackText: _aiFeedbackText,
          publishedAt: DateTime.utc(2026, 5, 31, 12),
        ),
      },
    );

    expect(findTextIgnoringWordJoiners(_aiFeedbackText), findsNothing);
    expect(find.byKey(_questionBubbleKey), findsNothing);
  });

  testWidgets('does not show AI feedback before both answers exist', (
    tester,
  ) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: sampleTodaySummary(
        coupleDate: _today,
        cards: [
          samplePreviewCard(authorUserId: _profile.id),
          samplePreviewCard(
            id: 'card-2',
            authorUserId: 'partner-id',
            previewPath: 'previews/card-2.png',
          ),
        ],
        question: StoryLoopQuestionSummary(
          question: _dailyQuestion,
          myAnswerExists: true,
          partnerAnswerExists: false,
          answerCount: 1,
        ),
      ),
      aiFeedbacks: {
        _dailyQuestion.dailyQuestionId: AiQuestionFeedback(
          dailyQuestionId: _dailyQuestion.dailyQuestionId,
          feedbackText: _aiFeedbackText,
          publishedAt: DateTime.utc(2026, 5, 31, 12),
        ),
      },
    );

    expect(findTextIgnoringWordJoiners(_aiFeedbackText), findsNothing);
  });

  testWidgets('keeps a proactive suggestion visible until it is swiped away', (
    tester,
  ) async {
    final suggestion = AiProactiveSuggestion(
      id: 'proactive-1',
      text: '날이 괜찮다면 함께 걷다가 마음에 드는 장면을 카드로 남겨도 좋겠다',
      kind: AiProactiveSuggestionKind.cardIdea,
      generatedAt: DateTime.now(),
      validUntil: DateTime.now().add(const Duration(hours: 1)),
      contextDate: '2026-05-31',
      hasCardToday: true,
    );
    final store = _FakeProactiveSuggestionStore();

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _todaySummaryWithMyCard(),
      recordingOverview: _recordingOverviewWithSavedSlot(),
      aiDashboard: _aiDashboard(personalizationEnabled: true),
      proactiveRepository: _FakeProactiveSuggestionRepository(suggestion),
      proactiveStore: store,
      proactiveLocationService: _FakeProactiveLocationService(),
    );

    expect(findTextIgnoringWordJoiners(suggestion.text), findsOneWidget);
    expect(find.byType(Dismissible), findsOneWidget);
    expect(
      find.byKey(const Key('ai-generated-content-indicator')),
      findsOneWidget,
    );

    await tester.pump(const Duration(minutes: 10));

    expect(findTextIgnoringWordJoiners(suggestion.text), findsOneWidget);

    await tester.drag(find.byType(Dismissible), const Offset(-320, 0));
    await tester.pumpAndSettle();

    expect(findTextIgnoringWordJoiners(suggestion.text), findsNothing);
    expect(store.dismissedSessions, hasLength(1));
  });

  testWidgets('reports a proactive suggestion with its visible snapshot', (
    tester,
  ) async {
    final safetyRepository = _FakeSafetyReportRepository();
    final suggestion = AiProactiveSuggestion(
      id: 'proactive-report',
      text: '날이 괜찮다면 함께 걷다가 마음에 드는 장면을 카드로 남겨도 좋겠다',
      kind: AiProactiveSuggestionKind.cardIdea,
      generatedAt: DateTime.now(),
      validUntil: DateTime.now().add(const Duration(hours: 1)),
      contextDate: '2026-05-31',
      hasCardToday: true,
    );

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _todaySummaryWithMyCard(),
      recordingOverview: _recordingOverviewWithSavedSlot(),
      aiDashboard: _aiDashboard(personalizationEnabled: true),
      proactiveRepository: _FakeProactiveSuggestionRepository(suggestion),
      proactiveStore: _FakeProactiveSuggestionStore(),
      proactiveLocationService: _FakeProactiveLocationService(),
      safetyReportRepository: safetyRepository,
    );

    await _submitVisibleAiReport(tester);

    expect(
      safetyRepository.requests.single.target,
      SafetyReportTarget(
        type: SafetyReportTargetType.aiProactiveSuggestion,
        id: suggestion.id,
        contentSnapshot: suggestion.text,
      ),
    );
  });

  testWidgets(
    'keeps the full proactive suggestion bubble height on a short screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 520);
      final suggestion = AiProactiveSuggestion(
        id: 'proactive-long',
        text:
            '자기 전에 편안한 자세로 기대앉아 서로의 일상에 대해 '
            '도란도란 이야기를 나누는 건 어때?',
        kind: AiProactiveSuggestionKind.dateIdea,
        generatedAt: DateTime.now(),
        validUntil: DateTime.now().add(const Duration(hours: 1)),
        contextDate: '2026-05-31',
        hasCardToday: true,
      );

      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        todaySummary: _todaySummaryWithMyCard(),
        recordingOverview: _recordingOverviewWithSavedSlot(),
        aiDashboard: _aiDashboard(personalizationEnabled: true),
        proactiveRepository: _FakeProactiveSuggestionRepository(suggestion),
        proactiveStore: _FakeProactiveSuggestionStore(),
        proactiveLocationService: _FakeProactiveLocationService(),
      );

      expect(find.byKey(_questionBubbleKey), findsOneWidget);
      expect(
        tester.getSize(find.byKey(_questionBubbleKey)).height,
        greaterThan(48),
      );
      final renderedText = find.descendant(
        of: find.byKey(_questionBubbleKey),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text
                      .toPlainText()
                      .replaceAll('\u2060', '')
                      .replaceAll('\uFFFC', '')
                      .replaceAll(RegExp(r'\s+'), ' ')
                      .trim() ==
                  suggestion.text,
        ),
      );
      expect(renderedText, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(renderedText).didExceedMaxLines,
        isFalse,
      );
    },
  );

  testWidgets('restores an undismissed suggestion after AI feedback ends', (
    tester,
  ) async {
    final suggestion = AiProactiveSuggestion(
      id: 'proactive-after-feedback',
      text: '둘의 답을 천천히 떠올리며 가볍게 산책을 나가도 좋은 하루겠다',
      kind: AiProactiveSuggestionKind.dateIdea,
      generatedAt: DateTime.now(),
      validUntil: DateTime.now().add(const Duration(hours: 1)),
      contextDate: '2026-05-31',
      hasCardToday: true,
    );

    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _completedTodaySummary(),
      recordingOverview: _recordingOverviewWithSavedSlot(),
      aiDashboard: _aiDashboard(personalizationEnabled: true),
      aiFeedbacks: {
        _dailyQuestion.dailyQuestionId: AiQuestionFeedback(
          dailyQuestionId: _dailyQuestion.dailyQuestionId,
          feedbackText: _aiFeedbackText,
          publishedAt: DateTime.utc(2026, 5, 31, 12),
        ),
      },
      proactiveRepository: _FakeProactiveSuggestionRepository(suggestion),
      proactiveStore: _FakeProactiveSuggestionStore(),
      proactiveLocationService: _FakeProactiveLocationService(),
      settle: false,
    );

    expect(findTextIgnoringWordJoiners(_aiFeedbackText), findsOneWidget);
    expect(findTextIgnoringWordJoiners(suggestion.text), findsNothing);

    await tester.pump(TransientHomeFeedbackPresenter.displayDuration);
    await tester.pump(TransientHomeFeedbackPresenter.fadeDuration);
    await tester.pump();

    expect(findTextIgnoringWordJoiners(_aiFeedbackText), findsNothing);
    expect(find.byType(Dismissible), findsOneWidget);
    expect(findTextIgnoringWordJoiners(suggestion.text), findsWidgets);
  });

  testWidgets(
    '\ube48 \uc0c1\ud0dc\uc640 \ub2f5\ubcc0 \uc804\ud6c4\uc5d0 \uac19\uc740 \uc704\uce58\uc758 \uc904\uc744 \uc0ac\uc6a9\ud55c\ub2e4',
    (tester) async {
      tester.view.physicalSize = const Size(360, 592);

      Future<double> lineTopFor(TodayStoryLoopSummary summary) async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await _pumpHome(
          tester,
          couple: _activeCouple,
          today: _today,
          todaySummary: summary,
        );
        return tester.getTopLeft(find.byKey(_storyClotheslineKey)).dy;
      }

      final emptyLineTop = await lineTopFor(
        _emptyTodaySummary(coupleDate: _today),
      );
      final unansweredLineTop = await lineTopFor(
        sampleTodaySummary(
          coupleDate: _today,
          question: StoryLoopQuestionSummary(
            question: _dailyQuestion,
            myAnswerExists: false,
            partnerAnswerExists: false,
            answerCount: 0,
          ),
        ),
      );
      final completedLineTop = await lineTopFor(
        sampleTodaySummary(
          coupleDate: _today,
          question: StoryLoopQuestionSummary(
            question: _dailyQuestion,
            myAnswerExists: true,
            partnerAnswerExists: true,
            answerCount: 2,
          ),
        ),
      );

      expect(unansweredLineTop, closeTo(emptyLineTop, 0.1));
      expect(completedLineTop, closeTo(emptyLineTop, 0.1));
    },
  );

  testWidgets(
    '\uce74\ub4dc \uc0c1\uc138\ub294 \uc911\uc559\uc5d0 \ud45c\uc2dc\ub418\uba70 \uce74\ub4dc \uc678\ubd80\uc640 \ub2eb\uae30 \ubc84\ud2bc\uc73c\ub85c \ub2eb\ud78c\ub2e4',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      final router = await _pumpRoutedHome(
        tester,
        todaySummary: sampleTodaySummary(
          coupleDate: _today,
          question: StoryLoopQuestionSummary(
            question: _dailyQuestion,
            myAnswerExists: false,
            partnerAnswerExists: false,
            answerCount: 0,
          ),
        ),
      );

      final thumbnail = find.byKey(_storyThumbnailKey('card-1'));
      await tester.tap(thumbnail);
      await tester.pumpAndSettle();

      final detailCard = find.byKey(_storyDetailCardKey('card-1'));
      expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);
      expect(tester.getSize(detailCard).width, greaterThanOrEqualTo(320));
      expect(tester.getCenter(detailCard).dx, closeTo(180, 0.5));
      expect(
        find.descendant(
          of: find.byKey(_storyDetailDismissTranslationKey),
          matching: find.byWidgetPredicate(
            (widget) => widget is ColoredBox && widget.color == Colors.black,
          ),
        ),
        findsNothing,
      );
      expect(find.byType(HomeScreen), findsOneWidget);

      await tester.tap(detailCard);
      await tester.pumpAndSettle();
      expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);

      await tester.tapAt(const Offset(4, 320));
      await tester.pumpAndSettle();
      expect(find.byKey(_storyDetailOverlayKey), findsNothing);
      expect(router.routeInformationProvider.value.uri.path, '/home');

      await tester.tap(thumbnail);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_storyDetailCloseButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_storyDetailOverlayKey), findsNothing);
    },
  );

  testWidgets('카드 더보기는 앱 스타일 바텀시트를 연다', (tester) async {
    await _pumpRoutedHome(
      tester,
      todaySummary: sampleTodaySummary(
        coupleDate: _today,
        cardCount: 1,
        cards: [samplePreviewCard(authorUserId: _profile.id)],
      ),
    );

    await tester.tap(find.byKey(_storyThumbnailKey('card-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_storyDetailMenuKey));
    await tester.pumpAndSettle();

    expect(find.byKey(_storyActionSheetKey('card-1')), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(PopupMenuButton), findsNothing);
    expect(find.text('다운로드'), findsOneWidget);
    expect(find.text('삭제'), findsOneWidget);
    expect(find.text('신고'), findsNothing);
  });

  testWidgets('카드와 질문을 기다리는 동안 빨랫줄만 유지한다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      storyLoopRepository: _PendingStoryLoopReadRepository(),
      settle: false,
    );

    expect(find.text(_storyLabel), findsNothing);
    expect(find.text(_storyLoadingMessage), findsNothing);
    expect(find.byKey(_storyClotheslineKey), findsOneWidget);
    expect(find.byKey(_storyAddButtonKey), findsNothing);
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
  });

  testWidgets(
    '\ub85c\ub4dc \uc2e4\ud328\ub294 \ubb38\uad6c \ub300\uc2e0 \uc7ac\uc2dc\ub3c4 \uc544\uc774\ucf58\uc744 \ubcf4\uc5ec\uc900\ub2e4',
    (tester) async {
      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        storyLoopRepository: _ThrowingStoryLoopReadRepository(),
      );

      expect(find.text(_storyLoadError), findsNothing);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    },
  );

  testWidgets(
    '\ucee4\ud50c \uc815\ubcf4\uac00 \uc5c6\uc73c\uba74 \ubcf5\uad6c\uc5d0 \ud544\uc694\ud55c \uc0c1\ud0dc \ubb38\uad6c\ub9cc \ubcf4\uc5ec\uc900\ub2e4',
    (tester) async {
      await _pumpHome(tester, couple: null, today: _today);

      expect(
        find.text(
          '\ucee4\ud50c \uc815\ubcf4\ub97c \ucc3e\uc744 \uc218 \uc5c6\uc5b4\uc694.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(_storyAddButtonKey), findsNothing);
      expect(
        find.text(
          '\uc624\ub298 \uc2a4\ud1a0\ub9ac\ub97c \uc544\uc9c1 \ud655\uc778\ud560 \uc218 \uc5c6\uc5b4\uc694.',
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    '\uc2dc\uc791\uc77c\uc774 \uc5c6\uc73c\uba74 \ubcf5\uad6c\uc5d0 \ud544\uc694\ud55c \uc0c1\ud0dc \ubb38\uad6c\ub9cc \ubcf4\uc5ec\uc900\ub2e4',
    (tester) async {
      await _pumpHome(tester, couple: _activeCoupleWithoutDate, today: _today);

      expect(
        find.text(
          '\ucc98\uc74c \ub9cc\ub09c \ub0a0\uc744 \uba3c\uc800 \uc785\ub825\ud574 \uc8fc\uc138\uc694.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(_storyAddButtonKey), findsNothing);
    },
  );

  testWidgets('내 카드가 있으면 흰 추가 버튼을 카드 안쪽에 둔다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: StoryLoopStatus.waitingPartnerCard,
        cardCount: 1,
        canEditStory: true,
        canAnswerQuestion: false,
        storyEditLocked: false,
        cards: [
          samplePreviewCard(
            authorUserId: _profile.id,
            submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
          ),
        ],
      ),
    );

    final thumbnail = find.byKey(_storyThumbnailKey('card-1'));
    expect(find.byKey(_storyLineKey), findsOneWidget);
    expect(find.byKey(_storyClotheslineKey), findsOneWidget);
    expect(thumbnail, findsOneWidget);
    expect(tester.widget<InkWell>(thumbnail).onTap, isNotNull);
    final addButton = find.byKey(_storyAddButtonKey);
    final addHalo = find.byKey(_storyAddHaloKey);
    expect(addButton, findsOneWidget);
    expect(addHalo, findsOneWidget);
    expect(tester.getSize(addButton), const Size.square(44));
    expect(tester.getSize(addHalo), const Size.square(44));
    expect(tester.getRect(thumbnail).overlaps(tester.getRect(addHalo)), isTrue);
    expect(
      tester.getCenter(addHalo),
      offsetMoreOrLessEquals(tester.getCenter(addButton), epsilon: 0.1),
    );
    expect(
      tester.getTopRight(addHalo).dx,
      lessThanOrEqualTo(tester.getTopRight(thumbnail).dx),
    );
    expect(
      tester.getBottomRight(addHalo).dy,
      lessThanOrEqualTo(tester.getBottomRight(thumbnail).dy),
    );
    final halo = tester.widget<DecoratedBox>(addHalo);
    final haloDecoration = halo.decoration as BoxDecoration;
    expect(haloDecoration.color, AppColors.white);
    expect(haloDecoration.shape, BoxShape.circle);
    expect(
      (tester.getSize(addHalo).width - tester.getSize(addButton).width) / 2,
      closeTo(0, 0.1),
    );
    expect(find.text(_storyEditAction), findsNothing);
  });

  testWidgets(
    '\uc0c1\ub300 \uce74\ub4dc\ub9cc \uc788\uc73c\uba74 \uc378\ub124\uc77c \uc606\uc5d0 \ub0b4 \uce74\ub4dc \ucd94\uac00 \ubc84\ud2bc\uc744 \ubcf4\uc5ec\uc900\ub2e4',
    (tester) async {
      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        todaySummary: _summaryWithoutQuestion(
          coupleDate: _today,
          loopStatus: StoryLoopStatus.waitingPartnerCard,
          cardCount: 1,
          canEditStory: true,
          canAnswerQuestion: false,
          storyEditLocked: false,
          cards: [
            samplePreviewCard(
              authorUserId: 'partner-id',
              submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
            ),
          ],
        ),
      );

      final partnerCard = find.byKey(_storyThumbnailKey('card-1'));
      final addButton = find.byKey(_storyAddButtonKey);
      final homeCenterX = tester.getCenter(find.byType(HomeScreen)).dx;
      expect(find.byKey(_storyLineKey), findsOneWidget);
      expect(find.byKey(_storyClotheslineKey), findsOneWidget);
      expect(partnerCard, findsOneWidget);
      expect(addButton, findsOneWidget);
      expect(tester.getCenter(addButton).dx, lessThan(homeCenterX));
      expect(tester.getCenter(partnerCard).dx, greaterThan(homeCenterX));
      expect(find.text(_storyCreateAction), findsNothing);
    },
  );

  testWidgets(
    '\ub450 \uce74\ub4dc\uac00 \ubaa8\uc774\uba74 \ub0b4 \uce74\ub4dc\uc640 \uc0c1\ub300 \uce74\ub4dc\ub97c \uc67c\ucabd\uacfc \uc624\ub978\ucabd\uc5d0 \ubcf4\uc5ec\uc900\ub2e4',
    (tester) async {
      await _pumpHome(
        tester,
        couple: _activeCouple,
        today: _today,
        todaySummary: _summaryWithoutQuestion(
          coupleDate: _today,
          loopStatus: null,
          cardCount: 2,
          storyEditLocked: false,
          canEditStory: false,
          canAnswerQuestion: false,
          cards: [
            samplePreviewCard(
              id: 'card-2',
              authorUserId: 'partner-id',
              previewPath: 'previews/card-2.png',
            ),
            samplePreviewCard(authorUserId: _profile.id),
          ],
        ),
      );

      final myCard = find.byKey(_storyThumbnailKey('card-1'));
      final partnerCard = find.byKey(_storyThumbnailKey('card-2'));
      expect(find.byKey(_storyLineKey), findsOneWidget);
      expect(find.byKey(_storyClotheslineKey), findsOneWidget);
      expect(myCard, findsOneWidget);
      expect(partnerCard, findsOneWidget);
      expect(find.byType(StoryCardPreviewSurface), findsNWidgets(2));
      expect(
        tester.getCenter(myCard).dx,
        lessThan(tester.getCenter(partnerCard).dx),
      );
      expect(
        tester.getCenter(myCard).dy,
        lessThan(tester.getCenter(find.byType(HomeScreen)).dy),
      );
      expect(find.byKey(_storyAddButtonKey), findsOneWidget);
      expect(find.text(_storyGenerating), findsNothing);
    },
  );

  testWidgets('여러 장의 홈 카드는 작은 라운드를 적용한 비정형 더미로 표시한다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: null,
        cardCount: 3,
        storyEditLocked: false,
        canEditStory: true,
        canAnswerQuestion: false,
        cards: [
          samplePreviewCard(
            id: 'card-3',
            authorUserId: _profile.id,
            previewPath: 'previews/card-3.png',
            submittedAt: DateTime.parse('2026-05-31T11:00:00Z'),
          ),
          samplePreviewCard(
            id: 'card-2',
            authorUserId: _profile.id,
            previewPath: 'previews/card-2.png',
            submittedAt: DateTime.parse('2026-05-31T10:00:00Z'),
          ),
          samplePreviewCard(
            authorUserId: _profile.id,
            submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
          ),
        ],
      ),
    );

    final surfaceFinder = find.byType(StoryCardPreviewSurface);
    final surface = tester.widget<StoryCardPreviewSurface>(surfaceFinder);
    final frontBorderFinder = find.byKey(_storyBorderKey('card-3'));
    expect(frontBorderFinder, findsOneWidget);
    final frontBorder = tester.widget<DecoratedBox>(frontBorderFinder);
    final frontBorderDecoration = frontBorder.decoration as BoxDecoration;
    final clip = tester.widget<ClipRRect>(
      find.descendant(of: surfaceFinder, matching: find.byType(ClipRRect)),
    );
    final imageFrame = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.descendant(
              of: surfaceFinder,
              matching: find.byType(ClipRRect),
            ),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final backLayerFinder = find.byKey(_storyStackLayerKey('card-3', 1));
    final furthestBackLayerFinder = find.byKey(
      _storyStackLayerKey('card-3', 2),
    );
    final backLayer = tester.widget<Transform>(backLayerFinder);
    final furthestBackLayer = tester.widget<Transform>(furthestBackLayerFinder);
    final backLayerContainer = tester.widget<Container>(
      find.descendant(of: backLayerFinder, matching: find.byType(Container)),
    );
    final backLayerDecoration = backLayerContainer.decoration! as BoxDecoration;

    expect(surface.surfaceKey, _storyThumbnailKey('card-3'));
    expect(frontBorder.position, DecorationPosition.foreground);
    expect(frontBorderDecoration.border, isNotNull);
    expect(
      (frontBorderDecoration.border! as Border).top.color,
      AppColors.settingsDivider,
    );
    expect(frontBorderDecoration.boxShadow, isNull);
    expect((imageFrame.decoration as BoxDecoration).boxShadow, isNull);
    expect(
      clip.borderRadius,
      BorderRadius.circular(StoryCardPreviewSurface.defaultCornerRadius),
    );
    expect(frontBorderDecoration.borderRadius, clip.borderRadius);
    expect(backLayer.transform.storage[1], isNegative);
    expect(furthestBackLayer.transform.storage[1], isPositive);
    expect(backLayerDecoration.color, AppColors.white);
    expect(backLayerDecoration.borderRadius, clip.borderRadius);
    expect(backLayerDecoration.border, isNull);
    expect(backLayerDecoration.boxShadow, isNotEmpty);
  });

  testWidgets('카드 상세는 가장 오래된 미확인 카드에서 시작해 오래된 순서로 넘긴다', (tester) async {
    final receiptRepository = _FakeStoryCardReadReceiptRepository();
    final cards = _stackCards();
    await _pumpRoutedHome(
      tester,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: null,
        cardCount: cards.length,
        storyEditLocked: false,
        canEditStory: true,
        canAnswerQuestion: false,
        cards: cards,
      ),
      stackItems: [
        _stackItem(cards[2], position: 1, isRead: true),
        _stackItem(cards[1], position: 2, isRead: false),
        _stackItem(cards[0], position: 3, isRead: false),
      ],
      receiptRepository: receiptRepository,
    );

    await tester.tap(find.byKey(_storyThumbnailKey('stack-card-3')));
    await tester.pumpAndSettle();

    expect(find.text('2 / 3'), findsOneWidget);
    expect(receiptRepository.acknowledgedCardIds, ['stack-card-2']);

    final currentCard = find.byKey(const Key('story-card-stack-stack-card-2'));
    await tester.tapAt(
      tester.getRect(currentCard).centerRight - const Offset(16, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 / 3'), findsOneWidget);
    expect(receiptRepository.acknowledgedCardIds, [
      'stack-card-2',
      'stack-card-3',
    ]);
  });

  testWidgets('모든 카드를 확인했다면 오래된 순서의 마지막인 최신 카드에서 시작한다', (tester) async {
    final receiptRepository = _FakeStoryCardReadReceiptRepository();
    final cards = _stackCards();
    await _pumpRoutedHome(
      tester,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: null,
        cardCount: cards.length,
        storyEditLocked: false,
        canEditStory: true,
        canAnswerQuestion: false,
        cards: cards,
      ),
      stackItems: [
        _stackItem(cards[2], position: 1, isRead: true),
        _stackItem(cards[1], position: 2, isRead: true),
        _stackItem(cards[0], position: 3, isRead: true),
      ],
      receiptRepository: receiptRepository,
    );

    await tester.tap(find.byKey(_storyThumbnailKey('stack-card-3')));
    await tester.pumpAndSettle();

    expect(find.text('3 / 3'), findsOneWidget);
    expect(receiptRepository.acknowledgedCardIds, isEmpty);
  });

  testWidgets('세로 네컷 상세는 상단과 하단 동작 영역을 침범하지 않는다', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    final stripCard = StoryLoopCardPreview(
      id: 'strip-card',
      authorUserId: _profile.id,
      previewPath: 'previews/strip-card.png',
      submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
      cardType: StoryCardType.fourCutStrip,
    );
    await _pumpRoutedHome(
      tester,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: null,
        cardCount: 1,
        storyEditLocked: false,
        canEditStory: true,
        canAnswerQuestion: false,
        cards: [stripCard],
      ),
      stackItems: [_stackItem(stripCard, position: 1, isRead: true)],
    );

    await tester.tap(find.byKey(_storyThumbnailKey('strip-card')));
    await tester.pumpAndSettle();

    final card = tester.getRect(find.byKey(_storyDetailCardKey('strip-card')));
    final close = tester.getRect(find.byKey(_storyDetailCloseButtonKey));
    final feature = tester.getRect(
      find.byKey(const Key('story-card-stack-feature')),
    );
    expect(card.top, greaterThanOrEqualTo(close.bottom + 8));
    expect(card.bottom, lessThanOrEqualTo(feature.top - 8));
  });

  testWidgets('카드 상세를 짧게 아래로 당기면 손가락을 따라간 뒤 원위치로 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    await _pumpRoutedHome(
      tester,
      todaySummary: sampleTodaySummary(coupleDate: _today),
    );

    await tester.tap(find.byKey(_storyThumbnailKey('card-1')));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_storyDetailCardKey('card-1'))),
    );
    await gesture.moveBy(const Offset(0, 24));
    await tester.pump(const Duration(milliseconds: 16));
    await gesture.moveBy(const Offset(0, 56));
    await tester.pump(const Duration(milliseconds: 300));

    final draggedTransform = tester.widget<Transform>(
      find.byKey(_storyDetailDismissTranslationKey),
    );
    expect(draggedTransform.transform.storage[13], greaterThan(0));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);
    final restoredTransform = tester.widget<Transform>(
      find.byKey(_storyDetailDismissTranslationKey),
    );
    expect(restoredTransform.transform.storage[13], closeTo(0, 0.01));
  });

  testWidgets('카드 상세를 화면 높이의 임계점보다 아래로 내리면 닫힌다', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    await _pumpRoutedHome(
      tester,
      todaySummary: sampleTodaySummary(coupleDate: _today),
    );

    await tester.tap(find.byKey(_storyThumbnailKey('card-1')));
    await tester.pumpAndSettle();

    await tester.timedDrag(
      find.byKey(_storyDetailCardKey('card-1')),
      const Offset(0, 180),
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(_storyDetailOverlayKey), findsNothing);
  });

  testWidgets('아래 흔들림이 섞인 가로 스와이프는 상세를 닫지 않고 카드만 넘긴다', (tester) async {
    final cards = _stackCards();
    await _pumpRoutedHome(
      tester,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: null,
        cardCount: cards.length,
        storyEditLocked: false,
        canEditStory: true,
        canAnswerQuestion: false,
        cards: cards,
      ),
      stackItems: [
        _stackItem(cards[2], position: 1, isRead: true),
        _stackItem(cards[1], position: 2, isRead: false),
        _stackItem(cards[0], position: 3, isRead: false),
      ],
      receiptRepository: _FakeStoryCardReadReceiptRepository(),
    );

    await tester.tap(find.byKey(_storyThumbnailKey('stack-card-3')));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.timedDrag(
      find.byKey(const Key('story-card-stack-stack-card-2')),
      const Offset(-220, 28),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(_storyDetailOverlayKey), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
  });

  testWidgets('카드 상태로 질문 준비 안내를 만들지 않는다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: StoryLoopStatus.questionPreparing,
        cardCount: 2,
        storyEditLocked: true,
        canEditStory: false,
        canAnswerQuestion: false,
        cards: [
          samplePreviewCard(authorUserId: _profile.id),
          samplePreviewCard(
            id: 'card-2',
            authorUserId: 'partner-id',
            previewPath: 'previews/card-2.png',
          ),
        ],
      ),
    );

    expect(findTextIgnoringWordJoiners(_questionPreparingPrompt), findsNothing);
    expect(find.byKey(_questionActionKey), findsNothing);
    expect(find.byType(HomeGuideRotator), findsOneWidget);
    expect(
      tester.widget<HomeGuideRotator>(find.byType(HomeGuideRotator)).guides,
      isNot(contains(HomeGuide.card)),
    );
  });

  testWidgets('집중 질문 중 완성된 카드 날짜에는 질문 안내를 만들지 않는다', (tester) async {
    await _pumpHome(
      tester,
      couple: _activeCouple,
      today: _today,
      todaySummary: _summaryWithoutQuestion(
        coupleDate: _today,
        loopStatus: StoryLoopStatus.cardOnlyCompleted,
        cardCount: 2,
        storyEditLocked: true,
        canEditStory: false,
        canAnswerQuestion: false,
        cards: [
          samplePreviewCard(authorUserId: _profile.id),
          samplePreviewCard(
            id: 'card-2',
            authorUserId: 'partner-id',
            previewPath: 'previews/card-2.png',
          ),
        ],
      ),
    );

    expect(findTextIgnoringWordJoiners(_questionPreparingPrompt), findsNothing);
    expect(find.byKey(_questionActionKey), findsNothing);
    expect(find.byKey(_storyAddButtonKey), findsOneWidget);
  });

  for (final scenario
      in <
        ({
          String name,
          bool myAnswerExists,
          bool partnerAnswerExists,
          bool showsQuestion,
          String removedMessage,
        })
      >[
        (
          name: '\uc0c1\ub300\ub9cc \ub2f5\ubcc0\ud55c \uc0c1\ud0dc',
          myAnswerExists: false,
          partnerAnswerExists: true,
          showsQuestion: true,
          removedMessage: _storyPartnerAnswered,
        ),
        (
          name: '\ub098\ub9cc \ub2f5\ubcc0\ud55c \uc0c1\ud0dc',
          myAnswerExists: true,
          partnerAnswerExists: false,
          showsQuestion: false,
          removedMessage: _storyWaitingAnswer,
        ),
        (
          name: '\ub458 \ub2e4 \ub2f5\ubcc0\ud55c \uc0c1\ud0dc',
          myAnswerExists: true,
          partnerAnswerExists: true,
          showsQuestion: false,
          removedMessage: _storyAiPlaceholder,
        ),
      ]) {
    testWidgets(
      '${scenario.name}\uc758 \ub0b4 \ub2f5\ubcc0 \uc0c1\ud0dc\uc5d0 \ub9de\ucdb0 \uc9c8\ubb38 \ubb38\uad6c\ub97c \ub178\ucd9c\ud55c\ub2e4',
      (tester) async {
        await _pumpHome(
          tester,
          couple: _activeCouple,
          today: _today,
          recordingOverview: _emptyRecordingOverview,
          todaySummary: sampleTodaySummary(
            coupleDate: _today,
            cards: [
              samplePreviewCard(authorUserId: _profile.id),
              samplePreviewCard(
                id: 'card-2',
                authorUserId: 'partner-id',
                previewPath: 'previews/card-2.png',
              ),
            ],
            question: StoryLoopQuestionSummary(
              question: _dailyQuestion,
              myAnswerExists: scenario.myAnswerExists,
              partnerAnswerExists: scenario.partnerAnswerExists,
              answerCount:
                  (scenario.myAnswerExists ? 1 : 0) +
                  (scenario.partnerAnswerExists ? 1 : 0),
            ),
          ),
        );

        expect(
          findTextIgnoringWordJoiners(_dailyQuestion.questionText),
          scenario.showsQuestion ? findsOneWidget : findsNothing,
        );
        expect(find.text(scenario.removedMessage), findsNothing);
        expect(find.text(_storyQuestionAction), findsNothing);
        expect(find.text(_storyAnswerAction), findsNothing);
        expect(
          findTextIgnoringWordJoiners(HomeGuide.recording.message),
          findsNothing,
        );
      },
    );
  }
}

class _LetterInbox implements HomeLetterRepository {
  final updates = StreamController<void>.broadcast();
  final letters = <HomeLetter>[];

  void deliver({bool reward = false}) {
    letters.add(
      HomeLetter(
        id: '${letters.length}',
        title: reward ? '100일 달성' : '서비스 점검 안내',
        body: '확인해 주세요.',
        isReward: reward,
      ),
    );
    updates.add(null);
  }

  @override
  Stream<void> changes(LetterRecipient recipient) => updates.stream;

  @override
  Future<List<HomeLetter>> unread(LetterRecipient recipient) async =>
      List.of(letters);

  @override
  Future<void> markRead(String id) async =>
      letters.removeWhere((item) => item.id == id);
}

Future<GoRouter> _pumpRoutedHome(
  WidgetTester tester, {
  required TodayStoryLoopSummary todaySummary,
  HomeLetterRepository? inbox,
  Couple? couple,
  CoupleRecordingOverview? recordingOverview,
  Map<String, AiQuestionFeedback> aiFeedbacks = const {},
  Set<String> processingAiFeedbackIds = const {},
  HomeFeedbackImpressionStore? feedbackImpressionStore,
  AiLearningDashboard? aiDashboard,
  SafetyReportRepository? safetyReportRepository,
  List<StoryCardStackItem>? stackItems,
  StoryCardReadReceiptRepository? receiptRepository,
}) async {
  final effectiveCouple = couple ?? _activeCouple;
  final storyRepository = FakeStoryLoopReadRepository(
    todaySummary: todaySummary,
  );
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (context, state) => const Scaffold(body: HomeScreen()),
      ),
      GoRoute(
        path: '/home/story',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('story editor route'))),
      ),
      GoRoute(
        path: '/home/question',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('question detail route'))),
      ),
      GoRoute(
        path: '/home/question/edit',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('question edit route'))),
      ),
      GoRoute(
        path: '/settings/character',
        builder: (context, state) => const Scaffold(
          body: Center(child: Text('character settings route')),
        ),
      ),
      GoRoute(
        path: '/home/recordings',
        builder: (context, state) => const Scaffold(
          body: Center(child: Text('recording library route')),
        ),
      ),
      GoRoute(
        path: '/ai',
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('AI route'))),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (inbox != null)
          homeLetterRepositoryProvider.overrideWithValue(inbox),
        coupleControllerProvider.overrideWithBuild(
          (ref, notifier) async => effectiveCouple,
        ),
        storyCardEditorPageBuilderProvider.overrideWithValue(
          (_) => const Scaffold(body: Text('카드 작성 미리보기')),
        ),
        todayControllerProvider.overrideWithBuild((ref, notifier) => _today),
        profileControllerProvider.overrideWithBuild(
          (ref, notifier) async => _profile,
        ),
        aiLearningControllerProvider.overrideWithBuild(
          (ref, notifier) async => aiDashboard ?? _aiDashboard(),
        ),
        storyLoopReadRepositoryProvider.overrideWithValue(storyRepository),
        todayStoryCardStacksProvider.overrideWith(
          (ref) => _loadTodayCardStacks(storyRepository, effectiveCouple),
        ),
        todayDailyQuestionProvider.overrideWith(
          (ref) => _loadTodayQuestion(storyRepository),
        ),
        storyCardStackProvider.overrideWith(
          (ref, request) => stackItems == null
              ? _loadStoryCardStack(storyRepository, request)
              : Future.value(stackItems),
        ),
        if (receiptRepository != null)
          storyCardReadReceiptRepositoryProvider.overrideWithValue(
            receiptRepository,
          ),
        aiQuestionFeedbackProvider.overrideWith(
          (ref, dailyQuestionId) => Stream.value(
            _aiFeedbackState(
              dailyQuestionId,
              aiFeedbacks: aiFeedbacks,
              processingIds: processingAiFeedbackIds,
            ),
          ),
        ),
        homeFeedbackImpressionStoreProvider.overrideWithValue(
          feedbackImpressionStore ?? _FakeHomeFeedbackImpressionStore(),
        ),
        if (recordingOverview != null)
          coupleRecordingOverviewControllerProvider.overrideWithBuild(
            (ref, notifier) => recordingOverview,
          ),
        if (safetyReportRepository != null)
          safetyReportRepositoryProvider.overrideWithValue(
            safetyReportRepository,
          ),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _pumpHome(
  WidgetTester tester, {
  required Couple? couple,
  required DateTime today,
  TodayStoryLoopSummary? todaySummary,
  StoryLoopReadRepository? storyLoopRepository,
  CoupleRecordingOverview? recordingOverview,
  Map<String, AiQuestionFeedback> aiFeedbacks = const {},
  Set<String> processingAiFeedbackIds = const {},
  HomeFeedbackImpressionStore? feedbackImpressionStore,
  AiLearningDashboard? aiDashboard,
  AiProactiveSuggestionRepository? proactiveRepository,
  AiProactiveSuggestionStore? proactiveStore,
  AiCurrentLocationService? proactiveLocationService,
  SafetyReportRepository? safetyReportRepository,
  AsyncValue<DailyQuestionDetailSnapshot?>? questionState,
  Future<DailyQuestionDetailSnapshot?>? questionRefreshFuture,
  TextScaler? textScaler,
  bool settle = true,
  ValueListenable<bool>? showHome,
  bool stubCapture = false,
}) async {
  final resolvedStoryRepository =
      storyLoopRepository ??
      FakeStoryLoopReadRepository(todaySummary: todaySummary);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (stubCapture)
          recordingCaptureControllerProvider.overrideWithBuild(
            (ref, notifier) => const RecordingCaptureState.idle(),
          ),
        coupleControllerProvider.overrideWithBuild(
          (ref, notifier) async => couple,
        ),
        todayControllerProvider.overrideWithBuild((ref, notifier) => today),
        profileControllerProvider.overrideWithBuild(
          (ref, notifier) async => _profile,
        ),
        aiLearningControllerProvider.overrideWithBuild(
          (ref, notifier) async => aiDashboard ?? _aiDashboard(),
        ),
        storyLoopReadRepositoryProvider.overrideWithValue(
          resolvedStoryRepository,
        ),
        todayStoryCardStacksProvider.overrideWith(
          (ref) => _loadTodayCardStacks(resolvedStoryRepository, couple),
        ),
        if (questionState != null)
          todayDailyQuestionProvider.overrideWithValue(questionState)
        else if (questionRefreshFuture != null)
          todayDailyQuestionProvider.overrideWith((ref) {
            final revision = ref.watch(_questionRefreshRevisionProvider);
            return revision == 0
                ? _loadTodayQuestion(resolvedStoryRepository)
                : questionRefreshFuture;
          })
        else
          todayDailyQuestionProvider.overrideWith(
            (ref) => _loadTodayQuestion(resolvedStoryRepository),
          ),
        storyCardStackProvider.overrideWith(
          (ref, request) =>
              _loadStoryCardStack(resolvedStoryRepository, request),
        ),
        aiQuestionFeedbackProvider.overrideWith(
          (ref, dailyQuestionId) => Stream.value(
            _aiFeedbackState(
              dailyQuestionId,
              aiFeedbacks: aiFeedbacks,
              processingIds: processingAiFeedbackIds,
            ),
          ),
        ),
        homeFeedbackImpressionStoreProvider.overrideWithValue(
          feedbackImpressionStore ?? _FakeHomeFeedbackImpressionStore(),
        ),
        if (proactiveRepository != null)
          aiProactiveSuggestionRepositoryProvider.overrideWithValue(
            proactiveRepository,
          ),
        if (proactiveStore != null)
          aiProactiveSuggestionStoreProvider.overrideWithValue(proactiveStore),
        if (proactiveLocationService != null)
          aiCurrentLocationServiceProvider.overrideWithValue(
            proactiveLocationService,
          ),
        if (recordingOverview != null)
          coupleRecordingOverviewControllerProvider.overrideWithBuild(
            (ref, notifier) => recordingOverview,
          ),
        if (safetyReportRepository != null)
          safetyReportRepositoryProvider.overrideWithValue(
            safetyReportRepository,
          ),
      ],
      child: MaterialApp(
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: Scaffold(
          body: showHome == null
              ? const HomeScreen()
              : ValueListenableBuilder(
                  valueListenable: showHome,
                  builder: (context, visible, _) =>
                      visible ? const HomeScreen() : const SizedBox.shrink(),
                ),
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
}

Future<TodayStoryCardStacks?> _loadTodayCardStacks(
  StoryLoopReadRepository repository,
  Couple? couple,
) async {
  final summary = await repository.fetchTodaySummary();
  if (summary == null) {
    return null;
  }

  final cardsByAuthor = <String, List<StoryLoopCardPreview>>{};
  for (final card in summary.cards) {
    cardsByAuthor.putIfAbsent(card.authorUserId, () => []).add(card);
  }
  final stacks = cardsByAuthor.entries
      .map((entry) {
        final cards = [
          ...entry.value,
        ]..sort((left, right) => right.submittedAt.compareTo(left.submittedAt));
        return StoryCardStackPreview(
          authorUserId: entry.key,
          latestCard: cards.first,
          latestCardIsFeatured: false,
          cardCount: cards.length,
          isMine: entry.key == _profile.id,
        );
      })
      .toList(growable: false);

  return TodayStoryCardStacks(
    coupleId: summary.coupleId,
    coupleDate: summary.coupleDate,
    accessMode: summary.accessMode,
    canCreateCard: couple?.canEditSharedData ?? summary.canEditStory,
    stacks: stacks,
  );
}

Future<DailyQuestionDetailSnapshot?> _loadTodayQuestion(
  StoryLoopReadRepository repository,
) async {
  final summary = await repository.fetchTodaySummary();
  final questionSummary = summary?.question;
  if (summary == null || questionSummary == null) {
    return null;
  }

  final question = questionSummary.question;
  return DailyQuestionDetailSnapshot(
    coupleId: summary.coupleId,
    coupleDate: summary.coupleDate,
    accessMode: summary.accessMode,
    canAnswerQuestion: summary.canAnswerQuestion,
    question: question,
    answerState: DailyQuestionAnswerState(
      dailyQuestionId: question.dailyQuestionId,
      status: question.status,
      myAnswerId: questionSummary.myAnswerExists ? 'my-answer-id' : null,
      myAnswerText: questionSummary.myAnswerExists ? '내 답변' : null,
      partnerAnswerExists: questionSummary.partnerAnswerExists,
      partnerAnswerId: questionSummary.partnerAnswerExists
          ? 'partner-answer-id'
          : null,
      partnerAnswerText: questionSummary.partnerAnswerExists ? '상대 답변' : null,
      answerCount: questionSummary.answerCount,
    ),
  );
}

DailyQuestionDetailSnapshot _questionSnapshot({
  required DailyQuestion question,
  required DateTime coupleDate,
  bool hasMyAnswer = false,
  bool hasPartnerAnswer = false,
}) {
  return DailyQuestionDetailSnapshot(
    coupleId: question.coupleId,
    coupleDate: coupleDate,
    accessMode: CoupleAccessMode.active,
    canAnswerQuestion: true,
    question: question,
    answerState: DailyQuestionAnswerState(
      dailyQuestionId: question.dailyQuestionId,
      status: question.status,
      myAnswerId: hasMyAnswer ? 'my-answer-id' : null,
      myAnswerText: hasMyAnswer ? '내 답변' : null,
      partnerAnswerExists: hasPartnerAnswer,
      partnerAnswerId: hasPartnerAnswer ? 'partner-answer-id' : null,
      partnerAnswerText: hasPartnerAnswer ? '상대 답변' : null,
      answerCount: (hasMyAnswer ? 1 : 0) + (hasPartnerAnswer ? 1 : 0),
    ),
  );
}

Future<List<StoryCardStackItem>> _loadStoryCardStack(
  StoryLoopReadRepository repository,
  StoryCardStackRequest request,
) async {
  final summary = await repository.fetchTodaySummary();
  final cards =
      summary?.cards
          .where((card) => card.authorUserId == request.authorUserId)
          .toList(growable: false) ??
      const <StoryLoopCardPreview>[];
  final orderedCards = [...cards]
    ..sort((left, right) => right.submittedAt.compareTo(left.submittedAt));

  return [
    for (var index = 0; index < orderedCards.length; index++)
      StoryCardStackItem(
        position: index + 1,
        card: StoryLoopCardDetail(
          id: orderedCards[index].id,
          authorUserId: orderedCards[index].authorUserId,
          previewPath: orderedCards[index].previewPath,
          sceneDataPath: 'scenes/${orderedCards[index].id}.json',
          hasPhoto: true,
          hasDrawing: false,
          hasText: false,
          submittedAt: orderedCards[index].submittedAt,
          revision: 1,
          previewUrl: orderedCards[index].previewUrl,
        ),
        isFeatured: false,
        canDelete: orderedCards[index].authorUserId == _profile.id,
        canFeature: orderedCards[index].authorUserId == _profile.id,
        isRead: true,
      ),
  ];
}

List<StoryLoopCardPreview> _stackCards() {
  return [
    samplePreviewCard(
      id: 'stack-card-3',
      authorUserId: 'partner-id',
      previewPath: 'previews/stack-card-3.png',
      submittedAt: DateTime.parse('2026-05-31T11:00:00Z'),
    ),
    samplePreviewCard(
      id: 'stack-card-2',
      authorUserId: 'partner-id',
      previewPath: 'previews/stack-card-2.png',
      submittedAt: DateTime.parse('2026-05-31T10:00:00Z'),
    ),
    samplePreviewCard(
      id: 'stack-card-1',
      authorUserId: 'partner-id',
      previewPath: 'previews/stack-card-1.png',
      submittedAt: DateTime.parse('2026-05-31T09:00:00Z'),
    ),
  ];
}

StoryCardStackItem _stackItem(
  StoryLoopCardPreview card, {
  required int position,
  required bool isRead,
}) {
  return StoryCardStackItem(
    position: position,
    card: StoryLoopCardDetail(
      id: card.id,
      authorUserId: card.authorUserId,
      previewPath: card.previewPath,
      sceneDataPath: 'scenes/${card.id}.json',
      hasPhoto: true,
      hasDrawing: false,
      hasText: false,
      submittedAt: card.submittedAt,
      revision: 1,
      cardType: card.cardType,
      previewUrl: card.previewUrl,
    ),
    isFeatured: false,
    canDelete: false,
    canFeature: false,
    isRead: isRead,
  );
}

class _FakeStoryCardReadReceiptRepository
    implements StoryCardReadReceiptRepository {
  final acknowledgedCardIds = <String>[];

  @override
  Future<bool> acknowledgeCard({required String cardId}) async {
    acknowledgedCardIds.add(cardId);
    return true;
  }
}

Future<void> _submitVisibleAiReport(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('ai-generated-content-indicator')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('ai-generated-content-report')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('safety-report-reason-unsafeAi')));
  await tester.pump();
  await tester.ensureVisible(find.byKey(const Key('safety-report-submit')));
  await tester.tap(find.byKey(const Key('safety-report-submit')));
  await tester.pumpAndSettle();
}

AiQuestionFeedbackState _aiFeedbackState(
  String dailyQuestionId, {
  required Map<String, AiQuestionFeedback> aiFeedbacks,
  required Set<String> processingIds,
}) {
  final feedback = aiFeedbacks[dailyQuestionId];
  if (feedback != null) {
    return AiQuestionFeedbackPublished(feedback);
  }

  if (processingIds.contains(dailyQuestionId)) {
    return const AiQuestionFeedbackProcessing();
  }

  return const AiQuestionFeedbackDisabled();
}

class _FakeHomeFeedbackImpressionStore implements HomeFeedbackImpressionStore {
  _FakeHomeFeedbackImpressionStore({Map<String, String>? lastShownByUser})
    : lastShownByUser = {...?lastShownByUser};

  final Map<String, String> lastShownByUser;

  @override
  Future<void> clearForUser(String userId) async {
    lastShownByUser.remove(userId);
  }

  @override
  Future<bool> hasShown({
    required String userId,
    required String dailyQuestionId,
  }) async {
    return lastShownByUser[userId] == dailyQuestionId;
  }

  @override
  Future<void> markShown({
    required String userId,
    required String dailyQuestionId,
  }) async {
    lastShownByUser[userId] = dailyQuestionId;
  }
}

class _FakeSafetyReportRepository implements SafetyReportRepository {
  final List<SafetyReportRequest> requests = [];

  @override
  Future<void> submit(SafetyReportRequest request) async {
    requests.add(request);
  }
}

class _PendingStoryLoopReadRepository implements StoryLoopReadRepository {
  final pending = Completer<TodayStoryLoopSummary?>();
  @override
  Future<TodayStoryLoopSummary?> fetchTodaySummary() {
    return pending.future;
  }

  @override
  Future<StoryLoopDetail?> fetchDetail(DateTime date) async {
    return null;
  }

  @override
  Future<List<StoryLoopMonthSummaryDay>> fetchMonthSummary(
    DateTime month,
  ) async {
    return const [];
  }
}

class _ThrowingStoryLoopReadRepository implements StoryLoopReadRepository {
  @override
  Future<TodayStoryLoopSummary?> fetchTodaySummary() async {
    throw Exception('story summary failed');
  }

  @override
  Future<StoryLoopDetail?> fetchDetail(DateTime date) async {
    return null;
  }

  @override
  Future<List<StoryLoopMonthSummaryDay>> fetchMonthSummary(
    DateTime month,
  ) async {
    return const [];
  }
}

final _today = DateTime(2026, 5, 31);

final _activeCouple = activeCouple(currentDate: _today);

final _activeCoupleWithoutDate = activeCoupleWithoutDate(currentDate: _today);

final _profile = UserProfile(
  id: 'user-id',
  displayName: '\uc5f0\uc778',
  birthDate: DateTime(2000),
  onboardingCompletedAt: DateTime(2026),
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _dailyQuestion = sampleDailyQuestion(assignedDate: _today);

final _questionRefreshRevisionProvider =
    NotifierProvider.autoDispose<_QuestionRefreshRevision, int>(
      _QuestionRefreshRevision.new,
    );

class _QuestionRefreshRevision extends Notifier<int> {
  @override
  int build() => 0;

  void advance() {
    state += 1;
  }
}

TodayStoryLoopSummary _completedTodaySummary() {
  return sampleTodaySummary(
    coupleDate: _today,
    cards: [
      samplePreviewCard(authorUserId: _profile.id),
      samplePreviewCard(
        id: 'card-2',
        authorUserId: 'partner-id',
        previewPath: 'previews/card-2.png',
      ),
    ],
    question: StoryLoopQuestionSummary(
      question: _dailyQuestion,
      myAnswerExists: true,
      partnerAnswerExists: true,
      answerCount: 2,
    ),
  );
}

TodayStoryLoopSummary _todaySummaryWithMyCard() {
  return _summaryWithoutQuestion(
    coupleDate: _today,
    loopStatus: StoryLoopStatus.waitingPartnerCard,
    cardCount: 1,
    storyEditLocked: false,
    canEditStory: true,
    canAnswerQuestion: false,
    cards: [samplePreviewCard(authorUserId: _profile.id)],
  );
}

AiLearningDashboard _aiDashboard({
  AiConsentStatus myConsent = AiConsentStatus.granted,
  AiConsentStatus partnerConsent = AiConsentStatus.granted,
  bool personalizationEnabled = false,
}) {
  return AiLearningDashboard(
    progress: AiLearningProgress(
      curriculumVersion: 1,
      completedCount: 0,
      totalCount: 24,
      stage: personalizationEnabled
          ? AiLearningStage.ready
          : AiLearningStage.collecting,
      domainProgress: const {},
      myConsent: myConsent,
      partnerConsent: partnerConsent,
      isEnabled:
          myConsent == AiConsentStatus.granted &&
          partnerConsent == AiConsentStatus.granted,
      foundationComplete: personalizationEnabled,
      memoryProcessingComplete: personalizationEnabled,
      personalizationStatus: personalizationEnabled
          ? AiPersonalizationStatus.ready
          : AiPersonalizationStatus.collecting,
      personalizationEnabled: personalizationEnabled,
      myPendingReviewCount: 0,
      partnerPendingReviewCount: 0,
    ),
    memories: const [],
  );
}

class _FakeProactiveSuggestionRepository
    implements AiProactiveSuggestionRepository {
  _FakeProactiveSuggestionRepository(this.suggestion);

  final AiProactiveSuggestion suggestion;

  @override
  Future<bool> claimImpression({
    required String contextDate,
    required String sessionId,
  }) async {
    return true;
  }

  @override
  Future<AiProactiveSuggestion> generate({
    required AiCurrentLocation? location,
  }) async {
    return suggestion;
  }
}

class _FakeProactiveSuggestionStore implements AiProactiveSuggestionStore {
  AiProactiveSuggestion? cachedSuggestion;
  final Set<String> dismissedSessions = {};

  @override
  Future<void> clearForUser(String userId) async {
    cachedSuggestion = null;
    dismissedSessions.clear();
  }

  @override
  Future<bool> hasDismissedInSession({
    required String userId,
    required String sessionId,
    required String contextDate,
  }) async {
    return dismissedSessions.contains(sessionId);
  }

  @override
  Future<AiProactiveSuggestion?> loadSuggestion(String userId) async {
    return cachedSuggestion;
  }

  @override
  Future<void> markDismissed({
    required String userId,
    required String sessionId,
    required String contextDate,
  }) async {
    dismissedSessions.add(sessionId);
  }

  @override
  Future<void> saveSuggestion(
    String userId,
    AiProactiveSuggestion suggestion,
  ) async {
    cachedSuggestion = suggestion;
  }
}

class _FakeProactiveLocationService implements AiCurrentLocationService {
  @override
  Future<AiCurrentLocation?> getCurrentLocation() async => null;
}

const _emptyRecordingOverview = CoupleRecordingOverview(
  slotLimit: 5,
  currentRecording: null,
  savedSlots: [],
);

CoupleRecordingOverview _recordingOverviewWithCurrentAudio() {
  final recordedAt = DateTime.utc(2026, 5, 31, 9);
  return CoupleRecordingOverview(
    slotLimit: 5,
    currentRecording: CurrentCoupleRecording(
      recordingId: 'recording-id',
      senderUserId: _profile.id,
      durationMs: 1200,
      recordedAt: recordedAt,
      revision: 1,
      updatedAt: recordedAt,
      audioUrl: 'https://example.com/current.m4a',
    ),
    savedSlots: const [],
  );
}

CoupleRecordingOverview _recordingOverviewWithSavedSlot() {
  final overview = _recordingOverviewWithCurrentAudio();
  final recordedAt = DateTime.utc(2026, 5, 31, 9);
  return CoupleRecordingOverview(
    slotLimit: overview.slotLimit,
    currentRecording: overview.currentRecording,
    savedSlots: [
      CoupleRecordingSlot(
        slotId: 'slot-id',
        slotIndex: 1,
        title: '첫 녹음',
        recordingId: 'saved-recording-id',
        senderUserId: _profile.id,
        durationMs: 1200,
        recordedAt: recordedAt,
        slotRevision: 1,
        createdByUserId: _profile.id,
        updatedByUserId: _profile.id,
        createdAt: recordedAt,
        updatedAt: recordedAt,
        audioUrl: 'https://example.com/saved.m4a',
      ),
    ],
  );
}

TodayStoryLoopSummary _emptyTodaySummary({required DateTime coupleDate}) {
  return TodayStoryLoopSummary(
    coupleId: 'couple-id',
    coupleDate: coupleDate,
    accessMode: CoupleAccessMode.active,
    loopId: null,
    loopStatus: null,
    storyEditLocked: false,
    canEditStory: true,
    canAnswerQuestion: false,
    cardCount: 0,
    cards: const [],
    question: null,
  );
}

TodayStoryLoopSummary _summaryWithoutQuestion({
  required DateTime coupleDate,
  required StoryLoopStatus? loopStatus,
  required int cardCount,
  required bool storyEditLocked,
  required bool canEditStory,
  required bool canAnswerQuestion,
  required List<StoryLoopCardPreview> cards,
}) {
  return TodayStoryLoopSummary(
    coupleId: 'couple-id',
    coupleDate: coupleDate,
    accessMode: CoupleAccessMode.active,
    loopId: 'loop-id',
    loopStatus: loopStatus,
    storyEditLocked: storyEditLocked,
    canEditStory: canEditStory,
    canAnswerQuestion: canAnswerQuestion,
    cardCount: cardCount,
    cards: cards,
    question: null,
  );
}
