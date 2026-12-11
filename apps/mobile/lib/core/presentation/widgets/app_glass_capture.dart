// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/src/internal/capture_pass.dart';
import 'package:liquid_glass_renderer/src/liquid_glass_capture.dart';

// Pinned renderer 1.0.0-dev.3 skips the entire subtree when first painted
// offscreen. Reuse its pass and render type while retaining that subtree.
class AppGlassCapture extends LiquidGlassCapture {
  const AppGlassCapture({required super.child, super.bleed, super.key});

  @override
  RenderLiquidGlassCapture createRenderObject(BuildContext context) =>
      _RenderAppGlassCapture(
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
        bleed: bleed,
      );
}

class _RenderAppGlassCapture extends RenderLiquidGlassCapture {
  _RenderAppGlassCapture({required super.devicePixelRatio, super.bleed});

  final _capturePass = CapturePass();

  @override
  Rect get captureRect => _capturePass.captureRect ?? (Offset.zero & size);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    // Keep the retained pass and foreground alive while a route is offscreen.
    // Its compositor hook restores capture coverage as the route enters.
    _capturePass.paint(
      context,
      offset,
      this,
      (context, offset) => context.paintChild(child!, offset),
      enabled: true,
      bleed: bleed,
    );
  }

  @override
  void dispose() {
    _capturePass.dispose();
    super.dispose();
  }
}
