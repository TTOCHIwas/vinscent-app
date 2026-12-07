import 'dart:async';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/safety/data/safety_report.dart';
import 'package:vinscent/features/safety/presentation/safety_report_sheet.dart';
import 'package:vinscent/features/story_loops/application/story_card_download_service.dart';
import 'package:vinscent/features/story_loops/application/today_story_card_stacks_provider.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_item.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_preview.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/data/story_loop_card_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_card_preview.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_interactive_viewport.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_stack_overlay.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';
import 'package:vinscent/core/storage/image_bytes_cache.dart';

import '../../../support/controlled_image_client.dart';

void main() {
  testWidgets('원본 로딩 중 닫아도 확대 복귀는 캐시 썸네일을 유지한다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    final bytes = (await tester.runAsync(testImageBytes))!;
    final original = Completer<HttpClientResponse>();
    final client = ControlledImageClient(
      Future.value(ImageBytesResponse(bytes)),
      responses: {'/original.png': original.future},
    );
    debugNetworkImageHttpClientProvider = () => client;
    addTearDown(() => debugNetworkImageHttpClientProvider = null);
    final item = _item(id: 'card-1', minute: 1);
    final preview = StoryLoopCardPreview(
      id: item.card.id,
      authorUserId: item.card.authorUserId,
      previewPath: item.card.previewPath,
      submittedAt: item.card.submittedAt,
      previewUrl: 'https://cache.invalid/thumbnail.png',
    );
    final tag = Object();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storyCardStackProvider.overrideWith(
            (ref, request) async => [
              StoryCardStackItem(
                position: 1,
                card: item.card.copyWith(
                  previewUrl: 'https://cache.invalid/original.png',
                ),
                isFeatured: false,
                canDelete: false,
                canFeature: false,
                isRead: true,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  StoryCardPreviewSurface(
                    transitionTag: tag,
                    previewUrl: preview.previewUrl,
                    width: 147,
                    cacheLogicalSize: const Size(147, 183.75),
                  ),
                  TextButton(
                    onPressed: () => showStoryCardStackOverlay(
                      context: context,
                      date: DateTime(2026, 9, 14),
                      stack: StoryCardStackPreview(
                        authorUserId: item.card.authorUserId,
                        latestCard: preview,
                        latestCardIsFeatured: false,
                        cardCount: 1,
                        isMine: true,
                      ),
                      transitionTag: tag,
                    ),
                    child: const Text('open'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => waitForImageFrame(tester.widget<Image>(find.byType(Image)).image),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
    expect(original.isCompleted, isFalse);
    await tester.tap(find.byKey(const Key('story-card-stack-close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(RawImage), findsWidgets);
    original.complete(ImageBytesResponse(bytes));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('확대 중 메타데이터가 도착해도 같은 Hero 상태를 유지한다', (tester) async {
    final metadata = Completer<List<StoryCardStackItem>>();
    final tag = Object();
    final item = _item(id: 'card-1', minute: 1);
    final preview = StoryLoopCardPreview(
      id: item.card.id,
      authorUserId: item.card.authorUserId,
      previewPath: item.card.previewPath,
      submittedAt: item.card.submittedAt,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storyCardStackProvider.overrideWith(
            (ref, request) => metadata.future,
          ),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: StoryCardPreviewSurface(
                  surfaceKey: const Key('open-card'),
                  transitionTag: tag,
                  surfaceBuilder: (context, surface) => Stack(
                    children: [
                      surface,
                      const Icon(Icons.add, key: Key('thumbnail-decoration')),
                    ],
                  ),
                  previewUrl: null,
                  width: 100,
                  onTap: () => showStoryCardStackOverlay(
                    context: context,
                    date: DateTime(2026, 9, 14),
                    stack: StoryCardStackPreview(
                      authorUserId: preview.authorUserId,
                      latestCard: preview,
                      latestCardIsFeatured: false,
                      cardCount: 2,
                      isMine: true,
                    ),
                    transitionTag: tag,
                    initialCardId: item.card.id,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open-card')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final hero = find.descendant(
      of: find.byKey(const Key('story-card-stack-overlay')),
      matching: find.byType(Hero),
    );
    final state = tester.state(hero);
    expect(find.byKey(const Key('thumbnail-decoration')), findsNothing);
    metadata.complete([item, _item(id: 'card-2', minute: 2)]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(tester.state(hero), same(state));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('story-card-stack-pages')),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(tester.state(hero), same(state));
    await tester.tap(find.byKey(const Key('story-card-stack-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open-card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'cached home image stays visible while detail metadata and original load',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      final bytes = (await tester.runAsync(testImageBytes))!;
      final original = Completer<HttpClientResponse>();
      final metadata = Completer<List<StoryCardStackItem>>();
      final client = ControlledImageClient(
        Future.value(ImageBytesResponse(bytes)),
        responses: {'/original.png': original.future},
      );
      debugNetworkImageHttpClientProvider = () => client;
      final base = _item(id: 'card-1', minute: 1);
      final preview = StoryLoopCardPreview(
        id: base.card.id,
        authorUserId: base.card.authorUserId,
        previewPath: base.card.previewPath,
        submittedAt: base.card.submittedAt,
        previewUrl: 'https://audit.invalid/thumbnail.png',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storyCardStackProvider.overrideWith(
              (ref, request) => metadata.future,
            ),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    StoryCardPreviewSurface(
                      previewUrl: preview.previewUrl,
                      width: 147,
                      cacheLogicalSize: const Size(147, 183.75),
                    ),
                    TextButton(
                      onPressed: () => showStoryCardStackOverlay(
                        context: context,
                        date: DateTime(2026, 9, 14),
                        stack: StoryCardStackPreview(
                          authorUserId: base.card.authorUserId,
                          latestCard: preview,
                          latestCardIsFeatured: false,
                          cardCount: 1,
                          isMine: true,
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => waitForImageFrame(tester.widget<Image>(find.byType(Image)).image),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.tap(find.text('open'));
      await tester.pump();
      final overlay = find.byKey(const Key('story-card-stack-overlay'));
      final images = find.descendant(
        of: overlay,
        matching: find.byType(RawImage),
      );
      expect(images, findsOneWidget);
      expect(client.requests, hasLength(1));
      metadata.complete([
        StoryCardStackItem(
          position: 1,
          card: base.card.copyWith(
            previewUrl: 'https://audit.invalid/original.png',
          ),
          isFeatured: false,
          canDelete: true,
          canFeature: false,
          isRead: true,
        ),
      ]);
      await tester.pump();
      await tester.pump();
      expect(images, findsOneWidget);
      expect(client.requests, hasLength(2));
      await tester.runAsync(() async {
        final ready = waitForImageFrame(
          tester
              .widget<Image>(
                find
                    .descendant(of: overlay, matching: find.byType(Image))
                    .first,
              )
              .image,
        );
        original.complete(ImageBytesResponse(bytes));
        await ready;
      });
      await tester.pump();
      expect(images, findsOneWidget);
      expect(
        tester.renderObject<RenderImage>(images).image!.width,
        greaterThan(147),
      );
      expect(client.requests, hasLength(2));
      await tester.pumpWidget(const SizedBox.shrink());
      debugNetworkImageHttpClientProvider = null;
      ImageBytesCache.shared.clear();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    },
  );
  testWidgets(
    'does not substitute another card when the requested historical ID is gone',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storyCardStackProvider.overrideWith(
              (ref, request) async => [_item(id: 'another-card', minute: 2)],
            ),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showStoryCardByIdOverlay(
                    context: context,
                    date: DateTime(2026, 9, 14),
                    authorUserId: 'author-id',
                    cardId: 'removed-card',
                    isMine: false,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await _open(tester);
      expect(find.text('이 카드는 더 이상 볼 수 없어요.'), findsOneWidget);
      expect(find.byKey(const Key('story-card-stack-menu')), findsNothing);
    },
  );
  testWidgets('opens the requested historical card directly from its ID', (
    tester,
  ) async {
    StoryCardStackRequest? requested;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storyCardStackProvider.overrideWith((ref, request) async {
            requested = request;
            return [
              _item(id: 'card-1', minute: 1),
              _item(id: 'card-2', minute: 2),
            ];
          }),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showStoryCardByIdOverlay(
                  context: context,
                  date: DateTime(2026, 9, 14),
                  authorUserId: 'author-id',
                  cardId: 'card-1',
                  isMine: false,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await _open(tester);
    expect(requested?.date, DateTime(2026, 9, 14));
    expect(requested?.authorUserId, 'author-id');
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.byKey(const Key('story-card-stack-overlay')), findsOneWidget);
  });
  testWidgets('호출 화면이 지정한 카드를 공통 상세보기의 초기 카드로 연다', (tester) async {
    final items = [
      _item(id: 'card-1', minute: 1),
      _item(id: 'card-2', minute: 2),
    ];
    await _pumpOverlay(tester, items: items, initialCardId: 'card-1');

    await _open(tester);

    expect(find.byKey(const Key('story-card-stack-overlay')), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('상대 카드의 공통 더보기에서 신고 시트를 연다', (tester) async {
    await _pumpOverlay(
      tester,
      items: [_item(id: 'card-1', minute: 1)],
      isMine: false,
    );

    await _open(tester);
    await tester.tap(find.byKey(const Key('story-card-stack-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('story-card-action-report-card-1')),
    );
    await tester.pumpAndSettle();

    final sheet = tester.widget<SafetyReportSheet>(
      find.byType(SafetyReportSheet),
    );
    expect(
      sheet.target,
      const SafetyReportTarget(
        type: SafetyReportTargetType.storyCard,
        id: 'card-1',
      ),
    );
  });

  testWidgets('공통 더보기에서 선택한 카드를 내려받고 상세보기는 유지한다', (tester) async {
    final downloader = _FakeStoryCardDownloader();
    await _pumpOverlay(
      tester,
      items: [_item(id: 'card-1', minute: 1)],
      downloader: downloader,
    );

    await _open(tester);
    await tester.tap(find.byKey(const Key('story-card-stack-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('story-card-action-download-card-1')),
    );
    await tester.pumpAndSettle();

    expect(downloader.cardIds, ['card-1']);
    expect(find.byKey(const Key('story-card-stack-overlay')), findsOneWidget);
    expect(find.text('카드를 갤러리에 저장했어요.'), findsOneWidget);
  });

  testWidgets('세로 네컷도 공통 상세보기의 상단과 하단 동작 영역을 침범하지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpOverlay(
      tester,
      items: [
        _item(id: 'card-1', minute: 1, cardType: StoryCardType.fourCutStrip),
      ],
    );

    await _open(tester);

    final card = tester.getRect(
      find.byKey(const Key('story-card-stack-card-1')),
    );
    final close = tester.getRect(
      find.byKey(const Key('story-card-stack-close')),
    );
    final feature = tester.getRect(
      find.byKey(const Key('story-card-stack-feature')),
    );
    expect(card.top, greaterThanOrEqualTo(close.bottom + 8));
    expect(card.bottom, lessThanOrEqualTo(feature.top - 8));
  });

  testWidgets('상세 카드 확대 후에는 한 손가락으로 이동하고 화면 넘김과 닫기를 막는다', (tester) async {
    final items = [
      _item(id: 'card-1', minute: 1),
      _item(id: 'card-2', minute: 2),
    ];
    await _pumpOverlay(tester, items: items, initialCardId: 'card-1');
    await _open(tester);

    final card = find.byKey(const Key('story-card-stack-card-1'));
    final center = tester.getCenter(card);
    final first = await tester.startGesture(center - const Offset(30, 0));
    final second = await tester.startGesture(center + const Offset(30, 0));
    await first.moveTo(center - const Offset(70, 0));
    await second.moveTo(center + const Offset(70, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pump();

    final viewport = tester.widget<StoryCardInteractiveViewport>(
      find.byType(StoryCardInteractiveViewport),
    );
    expect(viewport.controller.scale, greaterThan(1.5));

    final beforePan = viewport.controller.translation;
    await tester.drag(card, const Offset(0, 70));
    await tester.pumpAndSettle();

    expect(viewport.controller.translation.dy, greaterThan(beforePan.dy));
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.byKey(const Key('story-card-stack-overlay')), findsOneWidget);
  });
}

Future<void> _pumpOverlay(
  WidgetTester tester, {
  required List<StoryCardStackItem> items,
  String? initialCardId,
  bool isMine = true,
  StoryCardDownloader? downloader,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storyCardStackProvider.overrideWith(
          (ref, request) => Future.value(items),
        ),
        if (downloader != null)
          storyCardDownloaderProvider.overrideWithValue(downloader),
      ],
      child: MaterialApp(
        home: _OverlayLauncher(
          items: items,
          initialCardId: initialCardId,
          isMine: isMine,
        ),
      ),
    ),
  );
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

class _OverlayLauncher extends StatelessWidget {
  const _OverlayLauncher({
    required this.items,
    required this.initialCardId,
    required this.isMine,
  });

  final List<StoryCardStackItem> items;
  final String? initialCardId;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final latest = items.last.card;
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => showStoryCardStackOverlay(
            context: context,
            date: DateTime(2026, 9, 14),
            stack: StoryCardStackPreview(
              authorUserId: latest.authorUserId,
              latestCard: StoryLoopCardPreview(
                id: latest.id,
                authorUserId: latest.authorUserId,
                previewPath: latest.previewPath,
                submittedAt: latest.submittedAt,
                cardType: latest.cardType,
                previewUrl: latest.previewUrl,
              ),
              latestCardIsFeatured: false,
              cardCount: items.length,
              isMine: isMine,
            ),
            initialCardId: initialCardId,
          ),
          child: const Text('open'),
        ),
      ),
    );
  }
}

StoryCardStackItem _item({
  required String id,
  required int minute,
  StoryCardType cardType = StoryCardType.polaroid,
}) {
  return StoryCardStackItem(
    position: minute,
    card: StoryLoopCardDetail(
      id: id,
      authorUserId: 'author-id',
      previewPath: 'previews/$id.png',
      sceneDataPath: 'scenes/$id.json',
      hasPhoto: true,
      hasDrawing: false,
      hasText: false,
      submittedAt: DateTime(2026, 9, 14, 10, minute),
      revision: 1,
      cardType: cardType,
    ),
    isFeatured: false,
    canDelete: true,
    canFeature: true,
    isRead: true,
  );
}

class _FakeStoryCardDownloader implements StoryCardDownloader {
  final cardIds = <String>[];

  @override
  Future<void> download(String cardId) async {
    cardIds.add(cardId);
  }
}
