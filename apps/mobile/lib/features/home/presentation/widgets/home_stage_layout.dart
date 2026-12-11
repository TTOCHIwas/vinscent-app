import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/presentation/layout/app_landscape_layout.dart';
import '../../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import '../../../story_loops/data/story_card_scene.dart';
import 'home_shared_recording_scene.dart';

class HomeStageCardLayout {
  const HomeStageCardLayout({
    required this.contentWidth,
    required this.cardWidth,
    this.spread = false,
    this.trailingInset = 0,
  });

  static const topClearance = 36.0;
  final double contentWidth;
  final double cardWidth;
  final bool spread;
  final double trailingInset;
  double get height => topClearance + cardWidth / storyCardCanvasAspectRatio;
}

class HomeStageLayout extends StatefulWidget {
  const HomeStageLayout({
    super.key,
    required this.cardsBuilder,
    required this.clothesline,
    required this.scene,
    this.question,
    this.bottomSpacing = 0,
  });

  final Widget Function(BuildContext, HomeStageCardLayout) cardsBuilder;
  final Widget clothesline;
  final Widget scene;
  final Widget? question;
  final double bottomSpacing;

  @override
  State<HomeStageLayout> createState() => _HomeStageLayoutState();
}

class _HomeStageLayoutState extends State<HomeStageLayout> {
  Offset _origin = Offset.zero;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final media = MediaQuery.of(context);
      if (media.displayFeatures.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final box = this.context.findRenderObject();
          if (box is! RenderBox || !box.hasSize) return;
          final origin = box.localToGlobal(Offset.zero);
          if (_origin != origin) setState(() => _origin = origin);
        });
      }
      final safe = AppLandscapeLayout(
        viewport: media.size,
        features: media.displayFeatures,
        origin: _origin,
      ).safeRegion(constraints.biggest, avoidInPortrait: true);
      return Stack(
        children: [
          Positioned.fromRect(
            rect: safe,
            child: LayoutBuilder(builder: _buildContent),
          ),
        ],
      );
    },
  );

  Widget _buildContent(BuildContext context, BoxConstraints constraints) {
    if (constraints.biggest.isEmpty || !constraints.biggest.isFinite) {
      return const SizedBox.shrink();
    }
    final width = constraints.maxWidth;
    final bottomInset =
        ShellFloatingDockScope.horizontalOf(context) + widget.bottomSpacing;
    final height = math.max(0.0, constraints.maxHeight - bottomInset);
    final portrait = AppPortraitLayout.of(context);
    final spread =
        AppLandscapeLayout.of(context).isLandscape &&
        width >= 680 &&
        height >= 220 &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.6;
    final contentWidth = spread
        ? width
        : math.min(width, portrait.homeContentWidth);
    final targetSceneHeight = math.min(width, math.max(188.0, height * .55));
    final portraitHeightBound = math.max(
      98.0,
      (height - targetSceneHeight - 16 - HomeStageCardLayout.topClearance) *
          storyCardCanvasAspectRatio,
    );
    final cardWidth = spread
        ? ((width - 328) / 4).clamp(98.0, 224.0)
        : math.min(
            portraitHeightBound,
            math.min(
              portrait.homeCardWidth,
              math.max(0.0, (contentWidth - 16) / 2),
            ),
          );
    final cardHeight =
        HomeStageCardLayout.topClearance +
        cardWidth / storyCardCanvasAspectRatio;
    final trailingInset =
        spread && cardHeight > height - ShellFloatingDockScope.bottomOf(context)
        ? ShellFloatingDockScope.trailingOf(context)
        : 0.0;
    final cards = HomeStageCardLayout(
      contentWidth: contentWidth,
      cardWidth: cardWidth,
      spread: spread,
      trailingInset: trailingInset,
    );
    final top = spread ? HomeStageCardLayout.topClearance : cardHeight + 16;
    final sceneWidth = spread
        ? width - (cardWidth + 32 + trailingInset) * 2
        : width;
    final sceneExtent = math.min(
      600.0,
      math.min(sceneWidth, math.max(188.0, height - top - 12)),
    );
    final center = _HomeCenterScene(
      extent: sceneExtent,
      availableHeight: math.max(0, height - top - 12),
      scene: widget.scene,
      question: widget.question,
    );
    return SingleChildScrollView(
      key: const Key('home-stage-scroll'),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: contentWidth,
                height: HomeStageCardLayout.topClearance,
                child: widget.clothesline,
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: contentWidth,
                height: cardHeight,
                child: widget.cardsBuilder(context, cards),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: top),
              child: Align(alignment: Alignment.topCenter, child: center),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeCenterScene extends MultiChildRenderObjectWidget {
  _HomeCenterScene({
    required this.extent,
    required this.availableHeight,
    required Widget scene,
    Widget? question,
  }) : super(children: [scene, ?question]);

  final double extent;
  final double availableHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHomeCenterScene(extent, availableHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHomeCenterScene renderObject,
  ) {
    renderObject.extent = extent;
    renderObject.availableHeight = availableHeight;
  }
}

class _HomeSceneParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderHomeCenterScene extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _HomeSceneParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _HomeSceneParentData> {
  _RenderHomeCenterScene(this._extent, this._availableHeight);
  double _extent;
  double _availableHeight;

  set availableHeight(double value) {
    if (_availableHeight == value) return;
    _availableHeight = value;
    markNeedsLayout();
  }

  set extent(double value) {
    if (_extent == value) return;
    _extent = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _HomeSceneParentData) {
      child.parentData = _HomeSceneParentData();
    }
  }

  @override
  void performLayout() {
    final scene = firstChild!;
    final question = childAfter(scene);
    question?.layout(
      BoxConstraints(maxWidth: _extent * .58),
      parentUsesSize: true,
    );
    final questionHeight = question?.size.height ?? 0;
    final characterTop =
        HomeSharedRecordingScene.characterBounds.top /
        HomeSharedRecordingScene.referenceExtent;
    final fittingExtent = question == null
        ? _availableHeight
        : math.min(
            _availableHeight,
            (_availableHeight - questionHeight - 8) / (1 - characterTop),
          );
    final sceneExtent = fittingExtent
        .clamp(math.min(188.0, _extent), _extent)
        .toDouble();
    scene.layout(
      BoxConstraints.tight(Size.square(sceneExtent)),
      parentUsesSize: true,
    );
    final questionBottom = sceneExtent * characterTop - 8;
    final top = math.max(0.0, questionHeight - questionBottom);
    (scene.parentData! as ContainerBoxParentData<RenderBox>).offset = Offset(
      (_extent - sceneExtent) / 2,
      top,
    );
    if (question != null) {
      (question.parentData! as ContainerBoxParentData<RenderBox>).offset =
          Offset(
            (_extent - question.size.width) / 2,
            top + questionBottom - questionHeight,
          );
    }
    size = constraints.constrain(Size(_extent, sceneExtent + top));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
