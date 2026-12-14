import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../story_loops/data/story_card_scene.dart';
import '../../../../core/presentation/layout/app_portrait_layout.dart';
import 'home_stage_layout.dart';

typedef HomeHangingStoryCardBuilder = Widget Function(
  BuildContext context,
  double cardWidth,
);

enum HomeHangingStoryCardSize { standard, compact }

class HomeHangingStoryCards extends StatelessWidget {
  const HomeHangingStoryCards({
    super.key,
    required this.size,
    this.leadingBuilder,
    this.leftCardBuilder,
    this.rightCardBuilder,
    this.showClothesline = true,
    this.deferClothespins = false,
    this.homeLayout,
  }) : _galleryBuilders = null,
       _gallerySlotCount = null;

  const HomeHangingStoryCards.gallery({
    super.key,
    required List<HomeHangingStoryCardBuilder> cardBuilders,
    required int slotsPerRow,
    this.size = HomeHangingStoryCardSize.compact,
  }) : assert(slotsPerRow >= 1 && slotsPerRow <= 4),
       assert(cardBuilders.length <= slotsPerRow),
       _galleryBuilders = cardBuilders,
       _gallerySlotCount = slotsPerRow,
       showClothesline = true,
       deferClothespins = false,
       homeLayout = null,
       leadingBuilder = null,
       leftCardBuilder = null,
       rightCardBuilder = null;

  static const maximumContentWidth = 360.0;
  static const slotGap = 16.0;
  static const maximumStandardCardWidth = 152.0;
  static const maximumCompactCardWidth = 80.0;
  static const maximumStandardHeight =
      _cardTop + (maximumStandardCardWidth / storyCardCanvasAspectRatio);
  static const maximumCompactHeight = 148.0;

  static Size previewCacheSize(
    double aspectRatio, {
    double standardCardWidth = maximumStandardCardWidth,
  }) {
    final width =
        (standardCardWidth - 5) * aspectRatio / storyCardCanvasAspectRatio;
    return Size(width, width / aspectRatio);
  }

  static const _lineEdgeY = 10.0;
  static const _lineControlY = 36.0;
  static const _cardTop = HomeStageCardLayout.topClearance;
  static const _compactBottomClearance = 12.0;
  static const _leftRotation = -0.055;
  static const _rightRotation = 0.055;

  final HomeHangingStoryCardSize size;
  final bool showClothesline;
  final bool deferClothespins;
  final HomeStageCardLayout? homeLayout;
  final HomeHangingStoryCardBuilder? leadingBuilder;
  final HomeHangingStoryCardBuilder? leftCardBuilder;
  final HomeHangingStoryCardBuilder? rightCardBuilder;
  final List<HomeHangingStoryCardBuilder>? _galleryBuilders;
  final int? _gallerySlotCount;

  @override
  Widget build(BuildContext context) {
    if ((_galleryBuilders?.isEmpty ?? true) &&
        leadingBuilder == null &&
        leftCardBuilder == null &&
        rightCardBuilder == null) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = AppPortraitLayout.of(context);
        final maximumWidth =
            homeLayout?.contentWidth ?? layout.homeContentWidth;
        final contentWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth.clamp(0.0, maximumWidth).toDouble()
            : maximumWidth;
        final slotCount = _gallerySlotCount ?? (leadingBuilder == null ? 2 : 3);
        final resolvedSlotGap = slotCount == 3 ? 10.0 : slotGap;
        final slotWidth = math.max(
          0.0,
          (contentWidth - (resolvedSlotGap * (slotCount - 1))) / slotCount,
        );
        final maximumCardWidth =
            homeLayout?.cardWidth ??
            switch (size) {
              HomeHangingStoryCardSize.standard => layout.homeCardWidth,
              HomeHangingStoryCardSize.compact =>
                layout.isTablet ? 128.0 : maximumCompactCardWidth,
            };
        final bottomClearance = switch (size) {
          HomeHangingStoryCardSize.standard => 0.0,
          HomeHangingStoryCardSize.compact => _compactBottomClearance,
        };
        final heightBoundCardWidth = constraints.hasBoundedHeight
            ? math.max(
                    0.0,
                    constraints.maxHeight - _cardTop - bottomClearance,
                  ) *
                  storyCardCanvasAspectRatio
            : maximumCardWidth;
        final cardWidth = math.min(
          maximumCardWidth,
          math.min(slotWidth, heightBoundCardWidth),
        );
        final cardHeight = cardWidth / storyCardCanvasAspectRatio;
        final preferredHeight = _cardTop + cardHeight + bottomClearance;
        final maximumHeight =
            homeLayout?.height ??
            switch (size) {
              HomeHangingStoryCardSize.standard =>
                _cardTop + layout.homeCardWidth / storyCardCanvasAspectRatio,
              HomeHangingStoryCardSize.compact =>
                layout.isTablet ? 208.0 : maximumCompactHeight,
            };
        final contentHeight = constraints.hasBoundedHeight
            ? math.min(preferredHeight, constraints.maxHeight)
            : math.min(preferredHeight, maximumHeight);
        final builders =
            _galleryBuilders ??
            (leadingBuilder == null
                ? <HomeHangingStoryCardBuilder?>[
                    leftCardBuilder,
                    rightCardBuilder,
                  ]
                : <HomeHangingStoryCardBuilder?>[
                    leadingBuilder,
                    leftCardBuilder,
                    rightCardBuilder,
                  ]);
        final anchors = [
          for (var index = 0; index < builders.length; index++)
            homeLayout?.spread == true
                ? index == 0
                      ? 8 + cardWidth / 2
                      : contentWidth -
                            homeLayout!.trailingInset -
                            8 -
                            cardWidth / 2
                : (slotWidth / 2) + index * (slotWidth + resolvedSlotGap),
        ];

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: contentWidth,
            height: contentHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (showClothesline)
                  const Positioned.fill(child: HomeStoryClothesline()),
                for (var index = 0; index < builders.length; index++)
                  if (builders[index] case final builder?)
                    _HangingStoryCard(
                      anchorX: anchors[index],
                      anchorY: _lineY(anchors[index], contentWidth),
                      cardWidth: cardWidth,
                      rotation: _rotationFor(
                        index: index,
                        slotCount: slotCount,
                      ),
                      builder: builder,
                      deferClothespin: deferClothespins,
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  static double _lineY(double x, double width) {
    if (width <= 0) {
      return _lineEdgeY;
    }

    final t = x / width;
    final inverseT = 1 - t;
    return (inverseT * inverseT * _lineEdgeY) +
        (2 * inverseT * t * _lineControlY) +
        (t * t * _lineEdgeY);
  }

  double _rotationFor({required int index, required int slotCount}) {
    if (size != HomeHangingStoryCardSize.compact) {
      return 0;
    }
    if (slotCount == 2) {
      return index == 0 ? _leftRotation : _rightRotation;
    }
    if (slotCount != 3) return index.isEven ? _leftRotation : _rightRotation;
    return switch (index) {
      0 => _leftRotation,
      1 => 0,
      _ => _rightRotation,
    };
  }
}

class _HangingStoryCard extends StatelessWidget {
  const _HangingStoryCard({
    required this.anchorX,
    required this.anchorY,
    required this.cardWidth,
    required this.rotation,
    required this.builder,
    required this.deferClothespin,
  });

  final double anchorX;
  final double anchorY;
  final double cardWidth;
  final double rotation;
  final HomeHangingStoryCardBuilder builder;
  final bool deferClothespin;

  @override
  Widget build(BuildContext context) {
    final card = builder(context, cardWidth);
    return Positioned(
      left: anchorX - (cardWidth / 2),
      top: 0,
      width: cardWidth,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: HomeHangingStoryCards._cardTop),
            child: Transform.rotate(
              angle: rotation,
              alignment: Alignment.topCenter,
              child: deferClothespin
                  ? HomeHangingCardAttachment(
                      pinOffset: Offset(
                        cardWidth / 2,
                        anchorY - 4 - HomeHangingStoryCards._cardTop,
                      ),
                      child: card,
                    )
                  : card,
            ),
          ),
          if (!deferClothespin)
            Positioned(
              top: anchorY - 4,
              child: Transform.rotate(
                angle: rotation * 0.35,
                child: const _Clothespin(),
              ),
            ),
        ],
      ),
    );
  }
}

class HomeHangingCardAttachment extends InheritedWidget {
  const HomeHangingCardAttachment({
    required this.pinOffset,
    required super.child,
    super.key,
  });

  final Offset pinOffset;
  Offset get pinTip => pinOffset + const Offset(0, _Clothespin.height);

  static HomeHangingCardAttachment? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeHangingCardAttachment>();

  Widget pin({required Key key, Offset contentInset = Offset.zero}) =>
      Positioned(
        left: pinOffset.dx - contentInset.dx - 4.5,
        top: pinOffset.dy - contentInset.dy,
        child: _Clothespin(key: key),
      );

  @override
  bool updateShouldNotify(HomeHangingCardAttachment oldWidget) =>
      pinOffset != oldWidget.pinOffset;
}

class _Clothespin extends StatelessWidget {
  const _Clothespin({super.key});
  static const height = 25.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFD0AF7A),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: const Color(0xFF9D7B4D), width: 0.7),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: const Center(
        child: SizedBox(
          width: 5,
          child: Divider(height: 1, thickness: 0.7, color: Color(0xFF9D7B4D)),
        ),
      ),
    );
  }
}

class HomeStoryClothesline extends StatelessWidget {
  const HomeStoryClothesline({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(
    key: Key('home-story-clothesline'),
    painter: _ClotheslinePainter(
      edgeY: HomeHangingStoryCards._lineEdgeY,
      controlY: HomeHangingStoryCards._lineControlY,
    ),
  );
}

class _ClotheslinePainter extends CustomPainter {
  const _ClotheslinePainter({required this.edgeY, required this.controlY});

  final double edgeY;
  final double controlY;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, edgeY)
      ..quadraticBezierTo(size.width / 2, controlY, size.width, edgeY);
    final paint = Paint()
      ..color = const Color(0xFFAD8A5F)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ClotheslinePainter oldDelegate) {
    return edgeY != oldDelegate.edgeY || controlY != oldDelegate.controlY;
  }
}
