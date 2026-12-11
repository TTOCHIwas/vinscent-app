import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

class AppLandscapeLayout {
  const AppLandscapeLayout({
    required this.viewport,
    this.features = const [],
    this.textScale = 1,
    this.origin = Offset.zero,
  });

  factory AppLandscapeLayout.of(BuildContext context) {
    final media = MediaQuery.of(context);
    return AppLandscapeLayout(
      viewport: media.size,
      features: media.displayFeatures,
      textScale: media.textScaler.scale(1),
    );
  }

  final Size viewport;
  final List<ui.DisplayFeature> features;
  final double textScale;
  final Offset origin;

  bool get isLandscape => viewport.width > viewport.height;

  bool get hasSeparatingFeature => features.any(_separates);

  ({Rect primary, Rect secondary})? panes(
    Size size, {
    double primaryFraction = .42,
    double minimumPrimaryWidth = 260,
    double minimumSecondaryWidth = 300,
    double minimumHeight = 180,
    double padding = 16,
    double gap = 24,
  }) {
    if (!isLandscape || textScale > 1.6 || size.isEmpty) return null;
    var region = (Offset.zero & size).deflate(padding);
    for (final feature in features) {
      if (!_separates(feature)) continue;
      final bounds = _localFeature(feature, size);
      if (bounds.right < region.left ||
          bounds.left > region.right ||
          bounds.bottom < region.top ||
          bounds.top > region.bottom) {
        continue;
      }
      if (bounds.height > bounds.width) {
        final left = Rect.fromLTRB(
          region.left,
          region.top,
          bounds.left - gap / 2,
          region.bottom,
        );
        final right = Rect.fromLTRB(
          bounds.right + gap / 2,
          region.top,
          region.right,
          region.bottom,
        );
        if (left.width < minimumPrimaryWidth ||
            right.width < minimumSecondaryWidth ||
            region.height < minimumHeight) {
          return null;
        }
        return (primary: left, secondary: right);
      }
      final top = Rect.fromLTRB(
        region.left,
        region.top,
        region.right,
        bounds.top - gap / 2,
      );
      final bottom = Rect.fromLTRB(
        region.left,
        bounds.bottom + gap / 2,
        region.right,
        region.bottom,
      );
      region = top.height >= bottom.height ? top : bottom;
    }
    if (region.height < minimumHeight ||
        region.width < minimumPrimaryWidth + minimumSecondaryWidth + gap) {
      return null;
    }
    final width = (region.width - gap) * primaryFraction;
    final primaryWidth = width.clamp(
      minimumPrimaryWidth,
      region.width - gap - minimumSecondaryWidth,
    );
    return (
      primary: Rect.fromLTWH(
        region.left,
        region.top,
        primaryWidth,
        region.height,
      ),
      secondary: Rect.fromLTRB(
        region.left + primaryWidth + gap,
        region.top,
        region.right,
        region.bottom,
      ),
    );
  }

  Rect safeRegion(Size size, {bool avoidInPortrait = false}) {
    var region = Offset.zero & size;
    if (!isLandscape && !avoidInPortrait) return region;
    for (final feature in features) {
      if (!_separates(feature)) continue;
      final bounds = _localFeature(feature, size);
      if (bounds.right < region.left ||
          bounds.left > region.right ||
          bounds.bottom < region.top ||
          bounds.top > region.bottom) {
        continue;
      }
      final vertical = bounds.height > bounds.width;
      final first = Rect.fromLTRB(
        region.left,
        region.top,
        vertical ? bounds.left - 8 : region.right,
        vertical ? region.bottom : bounds.top - 8,
      );
      final second = Rect.fromLTRB(
        vertical ? bounds.right + 8 : region.left,
        vertical ? region.top : bounds.bottom + 8,
        region.right,
        region.bottom,
      );
      region = first.width * first.height >= second.width * second.height
          ? first
          : second;
    }
    return region.isEmpty ? Rect.zero : region;
  }

  Rect _localFeature(ui.DisplayFeature feature, Size size) =>
      feature.bounds.shift(-origin);

  bool _separates(ui.DisplayFeature feature) =>
      feature.type == ui.DisplayFeatureType.hinge ||
      (feature.type == ui.DisplayFeatureType.fold &&
          feature.state == ui.DisplayFeatureState.postureHalfOpened);
}

class AppLandscapePanes extends StatefulWidget {
  const AppLandscapePanes({
    super.key,
    required this.primary,
    required this.secondary,
    required this.fallback,
    this.primaryFraction = .42,
    this.minimumPrimaryWidth = 260,
    this.minimumSecondaryWidth = 300,
    this.minimumHeight = 180,
    this.padding = 16,
    this.origin,
  }) : paneBuilder = null;

  const AppLandscapePanes.builder({
    super.key,
    required this.paneBuilder,
    required this.fallback,
    this.primaryFraction = .42,
    this.minimumPrimaryWidth = 260,
    this.minimumSecondaryWidth = 300,
    this.minimumHeight = 180,
    this.padding = 16,
    this.origin,
  }) : primary = const SizedBox.shrink(),
       secondary = const SizedBox.shrink();

  final Widget Function(BuildContext, Rect, Rect)? paneBuilder;
  final Widget primary;
  final Widget secondary;
  final Widget fallback;
  final double primaryFraction;
  final double minimumPrimaryWidth;
  final double minimumSecondaryWidth;
  final double minimumHeight;
  final double padding;
  final Offset? origin;

  @override
  State<AppLandscapePanes> createState() => _AppLandscapePanesState();
}

class _AppLandscapePanesState extends State<AppLandscapePanes> {
  Offset? _origin;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final mediaLayout = AppLandscapeLayout.of(context);
      if (widget.origin == null && mediaLayout.features.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final box = this.context.findRenderObject();
          if (box is RenderBox && box.hasSize) {
            final origin = box.localToGlobal(Offset.zero);
            if (_origin != origin) setState(() => _origin = origin);
          }
        });
      }
      final layout = AppLandscapeLayout(
        viewport: mediaLayout.viewport,
        features: mediaLayout.features,
        textScale: mediaLayout.textScale,
        origin: widget.origin ?? _origin ?? mediaLayout.origin,
      );
      final panes = layout.panes(
        constraints.biggest,
        primaryFraction: widget.primaryFraction,
        minimumPrimaryWidth: widget.minimumPrimaryWidth,
        minimumSecondaryWidth: widget.minimumSecondaryWidth,
        minimumHeight: widget.minimumHeight,
        padding: widget.padding,
      );
      if (panes == null) {
        if (!layout.isLandscape || layout.features.isEmpty) {
          return widget.fallback;
        }
        return Stack(
          children: [
            Positioned.fromRect(
              rect: layout.safeRegion(constraints.biggest),
              child: widget.fallback,
            ),
          ],
        );
      }
      if (widget.paneBuilder case final builder?) {
        return builder(context, panes.primary, panes.secondary);
      }
      return Stack(
        children: [
          Positioned.fromRect(
            rect: panes.primary,
            child: KeyedSubtree(
              key: const ValueKey('landscape-primary'),
              child: widget.primary,
            ),
          ),
          Positioned.fromRect(
            rect: panes.secondary,
            child: KeyedSubtree(
              key: const ValueKey('landscape-secondary'),
              child: widget.secondary,
            ),
          ),
        ],
      );
    },
  );
}

class AppLandscapeContent extends StatelessWidget {
  static const defaultMaxWidth = 1120.0;

  const AppLandscapeContent({
    super.key,
    required this.child,
    this.maxWidth = defaultMaxWidth,
  });
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!AppLandscapeLayout.of(context).isLandscape) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: math.max(0, maxWidth)),
        child: child,
      ),
    );
  }
}
