import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../../core/presentation/navigation/app_shared_element.dart';
import '../../../story_loops/data/story_loop_card_detail.dart';
import '../../../story_loops/presentation/widgets/story_card_preview_surface.dart';
import '../../../story_loops/presentation/widgets/story_card_network_image.dart';

class CalendarStoryCardStack extends StatelessWidget {
  const CalendarStoryCardStack({
    super.key,
    required this.cards,
    this.currentUserId,
    this.onCardTap,
    this.onCardOpen,
  });

  static const _fallbackContentWidth = 360.0;
  static const _slotGap = 16.0;

  final List<StoryLoopCardDetail> cards;
  final String? currentUserId;
  final ValueChanged<StoryLoopCardDetail>? onCardTap;
  final void Function(StoryLoopCardDetail card, Object tag)? onCardOpen;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return const SizedBox.shrink();
    }

    final visibleCards = _orderedVisibleCards();
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = AppPortraitLayout.of(context);
        final availableWidth = constraints.hasBoundedWidth
            ? math.max(0.0, constraints.maxWidth)
            : _fallbackContentWidth;
        final contentWidth = layout.isTablet
            ? math.min(availableWidth, layout.cardPairWidth)
            : availableWidth;
        final gap = math.min(_slotGap, contentWidth);
        final cardWidth = math.max(0.0, (contentWidth - gap) / 2);

        if (visibleCards.length == 1) {
          return Center(
            child: _CalendarStoryCard(
              card: visibleCards.first,
              width: layout.isTablet
                  ? math.min(availableWidth, layout.calendarSingleCardWidth)
                  : cardWidth,
              onTap: _cardTapHandler(visibleCards.first),
              onOpen: onCardOpen,
            ),
          );
        }

        return Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CalendarStoryCard(
                card: visibleCards.first,
                width: cardWidth,
                onTap: _cardTapHandler(visibleCards.first),
                onOpen: onCardOpen,
              ),
              SizedBox(width: gap),
              _CalendarStoryCard(
                card: visibleCards[1],
                width: cardWidth,
                onTap: _cardTapHandler(visibleCards[1]),
                onOpen: onCardOpen,
              ),
            ],
          ),
        );
      },
    );
  }

  VoidCallback? _cardTapHandler(StoryLoopCardDetail card) {
    final callback = onCardTap;
    return callback == null ? null : () => callback(card);
  }

  List<StoryLoopCardDetail> _orderedVisibleCards() {
    final sortedCards = [...cards]
      ..sort((left, right) => left.submittedAt.compareTo(right.submittedAt));
    final userId = currentUserId;
    if (userId == null) {
      return sortedCards.take(2).toList(growable: false);
    }

    final orderedCards = <StoryLoopCardDetail>[
      ...sortedCards.where((card) => card.authorUserId == userId).take(1),
      ...sortedCards.where((card) => card.authorUserId != userId).take(1),
    ];
    if (orderedCards.length < 2) {
      orderedCards.addAll(
        sortedCards.where((card) => !orderedCards.contains(card)),
      );
    }
    return orderedCards.take(2).toList(growable: false);
  }
}

class _CalendarStoryCard extends StatelessWidget {
  const _CalendarStoryCard({
    required this.card,
    required this.width,
    this.onTap,
    this.onOpen,
  });

  final StoryLoopCardDetail card;
  final double width;
  final VoidCallback? onTap;
  final void Function(StoryLoopCardDetail card, Object tag)? onOpen;

  @override
  Widget build(BuildContext context) {
    final previewWidth = StoryCardPreviewSurface.widthInFourByFiveSlot(
      width,
      card.cardType,
      layoutVersion: card.layoutVersion,
    );
    return SizedBox(
      width: width,
      child: Center(
        child: AppSharedElementSource(
          key: ValueKey(card.id),
          builder: (context, tag) => StoryCardPreviewSurface(
            surfaceKey: ValueKey('calendar-story-card-${card.id}'),
            previewUrl: card.previewUrl,
            imageProvider: storyCardSizedNetworkImage(
              previewPath: card.previewPath,
              previewUrl: card.previewUrl,
              sourceSize: card.cardType.previewSizeFor(card.layoutVersion),
              maximumLogicalSize: Size(
                previewWidth,
                previewWidth /
                    card.cardType.canvasAspectRatioFor(card.layoutVersion),
              ),
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
            ),
            placeholderImageProvider: storyCardCachedPreviewImage(
              previewPath: card.previewPath,
              previewUrl: card.previewUrl,
            ),
            width: previewWidth,
            cardType: card.cardType,
            layoutVersion: card.layoutVersion,
            onTap: onOpen == null ? onTap : () => onOpen!(card, tag),
            semanticsLabel: '스토리 카드',
          ),
        ),
      ),
    );
  }
}
