import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/presentation/layout/app_landscape_layout.dart';

class MonthlyReviewViewport extends StatefulWidget {
  const MonthlyReviewViewport({super.key, required this.builder});

  final Widget Function(BuildContext, Size) builder;

  @override
  State<MonthlyReviewViewport> createState() => _MonthlyReviewViewportState();
}

class _MonthlyReviewViewportState extends State<MonthlyReviewViewport> {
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
            child: LayoutBuilder(
              builder: (context, constraints) => Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: math.min(1120, constraints.maxWidth),
                  height: constraints.maxHeight,
                  child: widget.builder(
                    context,
                    Size(
                      math.min(1120, constraints.maxWidth),
                      constraints.maxHeight,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class MonthlySectionLayout extends MultiChildRenderObjectWidget {
  MonthlySectionLayout({
    super.key,
    required this.sideBySide,
    required Widget primary,
    required Widget secondary,
    this.primaryFraction = .42,
    this.alignTop = false,
  }) : assert(primaryFraction > 0 && primaryFraction < 1),
       super(children: [primary, secondary]);

  final bool sideBySide;
  final double primaryFraction;
  final bool alignTop;

  static bool canSplit(BuildContext context, double width) =>
      AppLandscapeLayout.of(context).isLandscape &&
      width >= 640 &&
      MediaQuery.textScalerOf(context).scale(1) <= 1.6;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMonthlySection(sideBySide, primaryFraction, alignTop);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderMonthlySection renderObject,
  ) {
    renderObject.sideBySide = sideBySide;
    renderObject.primaryFraction = primaryFraction;
    renderObject.alignTop = alignTop;
  }
}

class _SectionParentData extends ContainerBoxParentData<RenderBox> {}

class RenderMonthlySection extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SectionParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SectionParentData> {
  RenderMonthlySection(this._sideBySide, this._primaryFraction, this._alignTop);
  bool _sideBySide;
  double _primaryFraction;
  bool _alignTop;

  set primaryFraction(double value) {
    if (_primaryFraction == value) return;
    _primaryFraction = value;
    markNeedsLayout();
  }

  set alignTop(bool value) {
    if (_alignTop == value) return;
    _alignTop = value;
    markNeedsLayout();
  }

  set sideBySide(bool value) {
    if (_sideBySide == value) return;
    _sideBySide = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SectionParentData) {
      child.parentData = _SectionParentData();
    }
  }

  @override
  void performLayout() {
    final primary = firstChild!;
    final secondary = lastChild!;
    final width = constraints.maxWidth;
    const gap = 32.0;
    final primaryWidth = _sideBySide ? (width - gap) * _primaryFraction : width;
    final secondaryWidth = _sideBySide ? width - gap - primaryWidth : width;
    primary.layout(
      BoxConstraints.tightFor(width: primaryWidth),
      parentUsesSize: true,
    );
    secondary.layout(
      BoxConstraints.tightFor(width: secondaryWidth),
      parentUsesSize: true,
    );
    final height = _sideBySide
        ? math.max(primary.size.height, secondary.size.height)
        : primary.size.height + gap + secondary.size.height;
    (primary.parentData! as _SectionParentData).offset = Offset(
      0,
      _sideBySide && !_alignTop ? (height - primary.size.height) / 2 : 0,
    );
    (secondary.parentData! as _SectionParentData).offset = _sideBySide
        ? Offset(
            primaryWidth + gap,
            _alignTop ? 0 : (height - secondary.size.height) / 2,
          )
        : Offset(0, primary.size.height + gap);
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
