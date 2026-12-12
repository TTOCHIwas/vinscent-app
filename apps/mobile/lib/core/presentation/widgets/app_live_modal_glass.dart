import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'app_glass_style.dart';
import 'app_modal_glass_filter.dart';

/// Keeps the blur target the same size while a modal moves across the display.
@visibleForTesting
Rect liveModalPass(Rect modal, Size viewport, double ratio) {
  final width = math.min(
    viewport.width,
    ((modal.width + 4) * ratio).ceil() / ratio,
  );
  final height = math.min(
    viewport.height,
    ((modal.height + 4) * ratio).ceil() / ratio,
  );
  final x = (modal.left - 2).clamp(0.0, viewport.width - width);
  final y = (modal.top - 2).clamp(0.0, viewport.height - height);
  return Rect.fromLTWH(
    (x * ratio).floor() / ratio,
    (y * ratio).floor() / ratio,
    width,
    height,
  );
}

class AppLiveModalGlass extends SingleChildRenderObjectWidget {
  const AppLiveModalGlass({
    required this.style,
    required this.radius,
    required this.pixelRatio,
    required this.viewport,
    required this.animation,
    required super.child,
    super.key,
  });

  final AppGlassStyle style;
  final double radius;
  final double pixelRatio;
  final Size viewport;
  final Animation<double>? animation;

  @override
  RenderAppLiveModalGlass createRenderObject(BuildContext context) =>
      RenderAppLiveModalGlass(this);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderAppLiveModalGlass renderObject,
  ) {
    renderObject.config = this;
  }
}

class RenderAppLiveModalGlass extends RenderProxyBox {
  RenderAppLiveModalGlass(this._config);

  AppLiveModalGlass _config;
  AppModalGlassFilter? _glass;
  Size? _prepared;
  final _clip = LayerHandle<ClipRectLayer>();
  final _blur = LayerHandle<BackdropFilterLayer>();
  final _surface = LayerHandle<BackdropFilterLayer>();
  bool _painted = false;

  @override
  bool get alwaysNeedsCompositing => true;

  set config(AppLiveModalGlass value) {
    if (attached && value.animation != _config.animation) {
      _config.animation?.removeListener(markNeedsPaint);
      value.animation?.addListener(markNeedsPaint);
    }
    if (_config.style != value.style ||
        _config.radius != value.radius ||
        _config.pixelRatio != value.pixelRatio) {
      _prepared = null;
    }
    _config = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _config.animation?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _config.animation?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _clip.layer = null;
    _blur.layer = null;
    _surface.layer = null;
    _glass?.dispose();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) return;
    final origin = localToGlobal(Offset.zero);
    final modal = origin & size;
    if (!modal.overlaps(Offset.zero & _config.viewport)) return;
    if (_prepared != size) {
      _prepared = size;
      _glass?.dispose();
      _glass = null;
      try {
        _glass = AppModalGlassFilter(
          style: _config.style,
          devicePixelRatio: _config.pixelRatio,
          size: size,
          radius: _config.radius,
        );
      } catch (error) {
        if (kDebugMode) {
          debugPrint('Live glass unavailable: $error');
        }
      }
    }
    if (_glass case final glass?) {
      final pass = liveModalPass(
        modal,
        _config.viewport,
        _config.pixelRatio,
      ).shift(-origin);
      final blur = _blur.layer ??= BackdropFilterLayer();
      final surface = _surface.layer ??= BackdropFilterLayer();
      blur.filter = glass.blur;
      // The shader writes transparent pixels outside the moving silhouette.
      // Replace the blur there so the underlying content stays sharp.
      surface
        ..filter = glass.liveFilter(pass)
        ..blendMode = BlendMode.src;
      _clip.layer = context.pushClipRect(true, offset, pass, (context, offset) {
        context.pushLayer(blur, (context, offset) {
          context.pushLayer(surface, (_, _) {}, offset);
        }, offset);
      }, oldLayer: _clip.layer);
      if (!_painted) {
        _painted = true;
        developer.Timeline.instantSync('AppModal.firstGlassPaint');
      }
    } else {
      context.canvas.drawRRect(
        RRect.fromRectAndRadius(offset & size, Radius.circular(_config.radius)),
        Paint()..color = _config.style.fallbackColor,
      );
    }
    super.paint(context, offset);
  }
}
