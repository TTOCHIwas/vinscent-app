import 'dart:async';
import 'dart:math' as math;

import '../../../../core/presentation/layout/app_portrait_layout.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../../core/presentation/navigation/app_shared_element.dart';
import '../../../../core/presentation/navigation/app_motion.dart';
import '../../../../core/presentation/widgets/app_glass_icon_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/widgets/home_hanging_story_cards.dart';
import '../../../safety/data/safety_report.dart';
import '../../../safety/presentation/safety_report_sheet.dart';
import '../../application/story_card_download_service.dart';
import '../../application/story_loop_realtime_controller.dart';
import '../../application/today_story_card_stacks_provider.dart';
import '../../data/story_card_download_failure.dart';
import '../../data/story_card_read_receipt_repository.dart';
import '../../data/story_card_stack_item.dart';
import '../../data/story_card_stack_preview.dart';
import '../../data/story_loop_card_detail.dart';
import '../../data/story_loop_card_preview.dart';
import '../../data/story_loop_write_repository.dart';
import 'story_card_action_sheet.dart';
import 'story_card_interactive_viewport.dart';
import 'story_card_preview_surface.dart';
import 'story_card_network_image.dart';
import 'story_card_swipe_dismiss_surface.dart';

Future<void> showStoryCardStackOverlay({
  required BuildContext context,
  required DateTime date,
  required StoryCardStackPreview stack,
  String? initialCardId,
  Object? transitionTag,
}) => _showStoryCardOverlay(
  context: context,
  date: date,
  authorUserId: stack.authorUserId,
  isMine: stack.isMine,
  preview: stack.latestCard,
  initialCardId: initialCardId,
  transitionTag: transitionTag,
);

Future<void> showStoryCardByIdOverlay({
  required BuildContext context,
  required DateTime date,
  required String authorUserId,
  required String cardId,
  required bool isMine,
  Object? transitionTag,
  StoryLoopCardPreview? preview,
}) => _showStoryCardOverlay(
  context: context,
  date: date,
  authorUserId: authorUserId,
  isMine: isMine,
  initialCardId: cardId,
  requireInitialCard: true,
  transitionTag: transitionTag,
  preview: preview,
);

Future<void> _showStoryCardOverlay({
  required BuildContext context,
  required DateTime date,
  required String authorUserId,
  required bool isMine,
  StoryLoopCardPreview? preview,
  String? initialCardId,
  bool requireInitialCard = false,
  Object? transitionTag,
}) {
  final barrierLabel = MaterialLocalizations.of(context)
      .modalBarrierDismissLabel;
  if (transitionTag == null) {
    return showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: barrierLabel,
      barrierColor: Colors.transparent,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) =>
          _StoryCardStackOverlay(
            date: date,
            authorUserId: authorUserId,
            isMine: isMine,
            preview: preview,
            initialCardId: initialCardId,
            requireInitialCard: requireInitialCard,
          ),
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
  return Navigator.of(context, rootNavigator: true).push<void>(
    AppSharedElementRoute<void>(
      barrierLabel: barrierLabel,
      reducedMotion: MediaQuery.disableAnimationsOf(context),
      builder: (context) => _StoryCardStackOverlay(
        date: date,
        authorUserId: authorUserId,
        isMine: isMine,
        preview: preview,
        initialCardId: initialCardId,
        requireInitialCard: requireInitialCard,
        transitionTag: transitionTag,
      ),
    ),
  );
}

class _StoryCardStackOverlay extends ConsumerStatefulWidget {
  const _StoryCardStackOverlay({
    required this.date,
    required this.authorUserId,
    required this.isMine,
    this.preview,
    this.initialCardId,
    this.requireInitialCard = false,
    this.transitionTag,
  });

  final DateTime date;
  final String authorUserId;
  final bool isMine;
  final StoryLoopCardPreview? preview;
  final String? initialCardId;
  final bool requireInitialCard;
  final Object? transitionTag;

  @override
  ConsumerState<_StoryCardStackOverlay> createState() =>
      _StoryCardStackOverlayState();
}

class _StoryCardStackOverlayState
    extends ConsumerState<_StoryCardStackOverlay> {
  static const _cardControlClearance = 56.0;

  PageController? _pageController;
  var _currentIndex = 0;
  var _isMutating = false;
  var _isCurrentCardZoomed = false;
  var _isViewportInteracting = false;
  final _acknowledgedCardIds = <String>{};
  final GlobalKey _transitionKey = GlobalKey();

  StoryCardStackRequest get _request => StoryCardStackRequest(
    date: widget.date,
    authorUserId: widget.authorUserId,
  );

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(storyCardStackProvider(_request));
    final loadedItems = itemsAsync.asData?.value;
    final items = loadedItems == null
        ? null
        : widget.requireInitialCard &&
              !loadedItems.any((item) => item.card.id == widget.initialCardId)
        ? <StoryCardStackItem>[]
        : _sortChronologically(loadedItems);
    if (items != null && items.isNotEmpty) {
      _initializePageController(items);
    }
    if (items != null && items.isNotEmpty && _currentIndex >= items.length) {
      _currentIndex = items.length - 1;
    }
    final currentItem = items == null || items.isEmpty
        ? null
        : items[_currentIndex];

    return KeyedSubtree(
      key: const Key('story-card-stack-overlay'),
      child: StoryCardSwipeDismissSurface(
        appearance: widget.transitionTag == null
            ? const AlwaysStoppedAnimation<double>(1)
            : ModalRoute.of(context)!.animation!
                  .drive(CurveTween(curve: AppMotion.curve)),
        animateDismissal: widget.transitionTag == null,
        enabled: !_isCurrentCardZoomed && !_isViewportInteracting,
        onDismissed: () => Navigator.of(context).pop(),
        child: BackdropGroup(
          child: SafeArea(
            minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Material(
              color: Colors.transparent,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: _cardControlClearance,
                    ),
                    child: _buildCardArea(itemsAsync, items),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    child: AppGlassIconButton(
                      shareBackdrop: true,
                      standalone: true,
                      buttonKey: const Key('story-card-stack-close'),
                      tooltip: '카드 상세 닫기',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 28),
                    ),
                  ),
                  if (items != null && items.length > 1)
                    Positioned(
                      top: 13,
                      left: 64,
                      right: 64,
                      child: Center(
                        child: Text(
                          '${_currentIndex + 1} / ${items.length}',
                          style: const TextStyle(
                            color: AppColors.textInverse,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  if (currentItem != null)
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: currentItem.canFeature ? 1 : 0,
                        child: IgnorePointer(
                          ignoring: !currentItem.canFeature || _isMutating,
                          child: AppGlassIconButton(
                            shareBackdrop: true,
                            standalone: true,
                            buttonKey: const Key('story-card-stack-feature'),
                            selected: currentItem.isFeatured,
                            tooltip: currentItem.isFeatured
                                ? '오늘의 사진으로 선택됨'
                                : '오늘의 사진으로 선택',
                            onPressed: () => _feature(currentItem),
                            icon: Icon(
                              currentItem.isFeatured
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (currentItem != null)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: AppGlassIconButton(
                        shareBackdrop: true,
                        standalone: true,
                        buttonKey: const Key('story-card-stack-menu'),
                        tooltip: '카드 메뉴',
                        onPressed: _isMutating
                            ? null
                            : () => unawaited(
                                _openActions(currentItem, items!.length),
                              ),
                        icon: const Icon(Icons.more_vert_rounded, size: 28),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardArea(
    AsyncValue<List<StoryCardStackItem>> itemsAsync,
    List<StoryCardStackItem>? items,
  ) {
    if (items != null && items.isNotEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          return PageView.builder(
            key: const Key('story-card-stack-pages'),
            controller: _pageController,
            physics: _isCurrentCardZoomed || _isViewportInteracting
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            itemCount: items.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
                _isCurrentCardZoomed = false;
                _isViewportInteracting = false;
              });
              _acknowledgeIfNeeded(items[index]);
            },
            itemBuilder: (context, index) {
              final item = items[index];
              return _InteractiveStoryCardPage(
                key: ValueKey('story-card-viewport-${item.card.id}'),
                active: index == _currentIndex,
                transitionTag: index == _currentIndex
                    ? widget.transitionTag
                    : null,
                transitionKey:
                    index == _currentIndex && widget.transitionTag != null
                    ? _transitionKey
                    : null,
                card: item.card,
                preview: widget.preview?.id == item.card.id
                    ? widget.preview
                    : null,
                semanticsLabel: '스토리 카드 ${index + 1}',
                onPrevious: index > 0 ? _previous : null,
                onNext: index + 1 < items.length ? _next : null,
                onZoomChanged: (isZoomed) {
                  if (index != _currentIndex ||
                      isZoomed == _isCurrentCardZoomed) {
                    return;
                  }
                  setState(() => _isCurrentCardZoomed = isZoomed);
                },
                onInteractionChanged: (isInteracting) {
                  if (index != _currentIndex ||
                      isInteracting == _isViewportInteracting) {
                    return;
                  }
                  setState(() => _isViewportInteracting = isInteracting);
                },
              );
            },
          );
        },
      );
    }

    if (itemsAsync.hasError) {
      return Center(
        child: IconButton(
          key: const Key('story-card-stack-retry'),
          tooltip: '다시 시도',
          color: AppColors.textInverse,
          onPressed: () => ref.invalidate(storyCardStackProvider(_request)),
          icon: const Icon(Icons.refresh_rounded, size: 28),
        ),
      );
    }

    if (items != null) {
      return Center(
        child: Text(
          widget.requireInitialCard ? '이 카드는 더 이상 볼 수 없어요.' : '남아 있는 카드가 없어요.',
          style: const TextStyle(color: AppColors.textInverse),
        ),
      );
    }

    final preview = widget.preview;
    if (preview == null) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.textInverse,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = math.min(
          constraints.maxWidth,
          constraints.maxHeight * preview.canvasAspectRatio,
        );
        return Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              StoryCardPreviewSurface(
                transitionTag: widget.transitionTag,
                transitionKey: widget.transitionTag == null
                    ? null
                    : _transitionKey,
                surfaceKey: Key('story-card-stack-${preview.id}'),
                previewUrl: preview.previewUrl,
                imageProvider: _cachedHomeImage(context, preview),
                cacheLogicalSize: _homeCacheSize(context, preview),
                animateReveal: false,
                width: cardWidth,
                cardType: preview.cardType,
                layoutVersion: preview.layoutVersion,
                semanticsLabel: '스토리 카드',
              ),
              const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textInverse,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _previous() {
    _pageController?.previousPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() {
    _pageController?.nextPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  List<StoryCardStackItem> _sortChronologically(
    List<StoryCardStackItem> items,
  ) {
    return [...items]..sort((left, right) {
      final submittedAtOrder = left.card.submittedAt.compareTo(
        right.card.submittedAt,
      );
      if (submittedAtOrder != 0) {
        return submittedAtOrder;
      }
      return left.card.id.compareTo(right.card.id);
    });
  }

  void _initializePageController(List<StoryCardStackItem> items) {
    if (_pageController != null) {
      return;
    }

    final preferredIndex = widget.initialCardId == null
        ? -1
        : items.indexWhere((item) => item.card.id == widget.initialCardId);
    final firstUnreadIndex = items.indexWhere((item) => !item.isRead);
    _currentIndex = preferredIndex >= 0
        ? preferredIndex
        : firstUnreadIndex >= 0
        ? firstUnreadIndex
        : items.length - 1;
    _pageController = PageController(initialPage: _currentIndex);
    final initialItem = items[_currentIndex];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _acknowledgeIfNeeded(initialItem);
      }
    });
  }

  void _acknowledgeIfNeeded(StoryCardStackItem item) {
    if (item.isRead || !_acknowledgedCardIds.add(item.card.id)) {
      return;
    }
    unawaited(_acknowledge(item.card.id));
  }

  Future<void> _acknowledge(String cardId) async {
    try {
      final acknowledged = await ref
          .read(storyCardReadReceiptRepositoryProvider)
          .acknowledgeCard(cardId: cardId);
      if (!acknowledged) {
        _acknowledgedCardIds.remove(cardId);
      }
    } catch (_) {
      _acknowledgedCardIds.remove(cardId);
    }
  }

  Future<void> _feature(StoryCardStackItem item) async {
    if (_isMutating || !item.canFeature || item.isFeatured) {
      return;
    }
    setState(() => _isMutating = true);
    try {
      await ref
          .read(storyLoopWriteRepositoryProvider)
          .setFeaturedCard(item.card.id);
      _refreshCards();
    } catch (_) {
      if (mounted) {
        _showMessage('오늘의 사진을 선택하지 못했어요.');
      }
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _openActions(StoryCardStackItem item, int itemCount) async {
    final action = await showStoryCardActionSheet(
      context: context,
      cardId: item.card.id,
      showDelete: item.canDelete,
      showReport: !widget.isMine,
    );
    if (!mounted || action == null) {
      return;
    }

    switch (action) {
      case StoryCardAction.download:
        await _download(item);
      case StoryCardAction.delete:
        await _delete(item, itemCount);
      case StoryCardAction.report:
        await _report(item);
    }
  }

  Future<void> _delete(StoryCardStackItem item, int itemCount) async {
    if (_isMutating || !item.canDelete) {
      return;
    }
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: '이 카드를 삭제할까?',
      message: '삭제한 카드는 다시 복구할 수 없어',
      confirmLabel: '삭제',
    );
    if (!confirmed || !mounted) {
      return;
    }

    setState(() => _isMutating = true);
    try {
      await ref.read(storyLoopWriteRepositoryProvider).deleteCard(item.card.id);
      if (!mounted) {
        return;
      }
      if (itemCount == 1) {
        _refreshCards();
        Navigator.of(context).pop();
        return;
      }
      if (_currentIndex == itemCount - 1) {
        _currentIndex -= 1;
      }
      _refreshCards();
    } catch (_) {
      if (mounted) {
        _showMessage('카드를 삭제하지 못했어요.');
      }
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _download(StoryCardStackItem item) async {
    if (_isMutating) {
      return;
    }
    setState(() => _isMutating = true);
    try {
      await ref.read(storyCardDownloaderProvider).download(item.card.id);
      if (mounted) {
        _showMessage('카드를 갤러리에 저장했어요.');
      }
    } on StoryCardDownloadException {
      if (mounted) {
        _showMessage('카드를 저장하지 못했어요.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('카드를 저장하지 못했어요.');
      }
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _report(StoryCardStackItem item) {
    return showSafetyReportSheet(
      context: context,
      target: SafetyReportTarget(
        type: SafetyReportTargetType.storyCard,
        id: item.card.id,
      ),
    );
  }

  void _refreshCards() {
    ref.invalidate(storyCardStackProvider(_request));
    ref.invalidate(todayStoryCardStacksProvider);
    ref.read(storyLoopRealtimeControllerProvider.notifier).refreshReadModels();
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _InteractiveStoryCardPage extends StatefulWidget {
  const _InteractiveStoryCardPage({
    super.key,
    required this.active,
    required this.card,
    required this.semanticsLabel,
    required this.onZoomChanged,
    required this.onInteractionChanged,
    this.onPrevious,
    this.onNext,
    this.preview,
    this.transitionTag,
    this.transitionKey,
  });

  final bool active;
  final StoryLoopCardDetail card;
  final String semanticsLabel;
  final ValueChanged<bool> onZoomChanged;
  final ValueChanged<bool> onInteractionChanged;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final StoryLoopCardPreview? preview;
  final Object? transitionTag;
  final GlobalKey? transitionKey;

  @override
  State<_InteractiveStoryCardPage> createState() =>
      _InteractiveStoryCardPageState();
}

class _InteractiveStoryCardPageState extends State<_InteractiveStoryCardPage> {
  late final StoryCardViewportController _viewportController;
  var _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _viewportController = StoryCardViewportController()
      ..addListener(_handleViewportChanged);
  }

  @override
  void didUpdateWidget(covariant _InteractiveStoryCardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active) {
      _viewportController.reset();
      widget.onInteractionChanged(false);
    }
  }

  @override
  void dispose() {
    _viewportController
      ..removeListener(_handleViewportChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StoryCardInteractiveViewport(
      controller: _viewportController,
      aspectRatio: widget.card.canvasAspectRatio,
      builder: (context, contentSize, gestures) {
        return StoryCardViewportGestureRegion(
          gestures: gestures,
          onInteractionChanged: widget.onInteractionChanged,
          child: Stack(
            fit: StackFit.expand,
            children: [
              StoryCardPreviewSurface(
                transitionTag: widget.transitionTag,
                transitionKey: widget.transitionKey,
                surfaceKey: Key('story-card-stack-${widget.card.id}'),
                previewUrl: widget.card.previewUrl,
                imageProvider: storyCardOriginalNetworkImage(
                  previewPath: widget.card.previewPath,
                  previewUrl: widget.card.previewUrl,
                ),
                gaplessPlayback: true,
                animateReveal: false,
                loadingBuilder: widget.preview == null
                    ? null
                    : (context) => StoryCardPreviewSurface(
                        previewUrl: widget.preview!.previewUrl,
                        imageProvider: _cachedHomeImage(
                          context,
                          widget.preview!,
                        ),
                        cacheLogicalSize: _homeCacheSize(
                          context,
                          widget.preview!,
                        ),
                        width: contentSize.width,
                        cardType: widget.preview!.cardType,
                        layoutVersion: widget.preview!.layoutVersion,
                        animateReveal: false,
                      ),
                width: contentSize.width,
                cardType: widget.card.cardType,
                layoutVersion: widget.card.layoutVersion,
                semanticsLabel: widget.semanticsLabel,
              ),
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: _isZoomed,
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: widget.onPrevious,
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: widget.onNext,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleViewportChanged() {
    final isZoomed = _viewportController.isZoomed;
    if (isZoomed == _isZoomed) {
      return;
    }
    setState(() => _isZoomed = isZoomed);
    if (widget.active) {
      widget.onZoomChanged(isZoomed);
    }
  }
}

Size _homeCacheSize(BuildContext context, StoryLoopCardPreview card) {
  return HomeHangingStoryCards.previewCacheSize(
    card.canvasAspectRatio,
    standardCardWidth: AppPortraitLayout.of(context).homeCardWidth,
  );
}

ImageProvider? _cachedHomeImage(
  BuildContext context,
  StoryLoopCardPreview card,
) => homeStoryCardNetworkImage(
  card: card,
  maximumLogicalSize: _homeCacheSize(context, card),
  pixelRatio: MediaQuery.devicePixelRatioOf(context),
);
