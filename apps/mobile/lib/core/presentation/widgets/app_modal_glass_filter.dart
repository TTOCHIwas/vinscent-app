// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/internal/flutter_gpu_geometry_renderer.dart';
import 'package:liquid_glass_renderer/src/internal/render_liquid_glass_geometry.dart';
import 'package:liquid_glass_renderer/src/matte_scale_flag.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_layer.dart';
import 'package:liquid_glass_renderer/src/rendering/liquid_glass_render_object.dart';
import 'package:liquid_glass_renderer/src/shaders.dart';

import 'app_glass_style.dart';

/// Reuses the dock material and modal geometry while sampling the live backdrop.
class AppModalGlassFilter {
  AppModalGlassFilter({
    required AppGlassStyle style,
    required double devicePixelRatio,
    required Size size,
    required double radius,
  }) : _deviceScale = devicePixelRatio,
       _shader = _program!.fragmentShader(),
       _geometry = FlutterGpuGeometryRenderer.tryCreateCached(
         ShaderKeys.gpuGeometryShaderBundle,
       )! {
    final settings = style.settings;
    final deviceScale = _deviceScale;
    final logicalOutset = settings.contourWidth + 1 / deviceScale;
    final padding = (logicalOutset * deviceScale).ceilToDouble();
    final width = size.width * deviceScale;
    final height = size.height * deviceScale;
    final matteScale = resolveMatteScale(devicePixelRatio: deviceScale);
    final radiusPx = math.min(radius, size.shortestSide / 2) * deviceScale;

    // Reuse the package's settings and appearance uniform binding. The
    // geometry and backdrop bindings below are the inputs specific to a modal.
    final material = RenderLiquidGlassLayer(
      defaultRenderShader: _shader,
      materialRenderShader: _shader,
      tintRenderShader: _shader,
      backdropKey: null,
      devicePixelRatio: deviceScale,
      settings: settings,
      defaultAppearance: style.appearance,
      link: GeometryRenderLink(),
    );
    material.dispose();

    try {
      final matte = _geometry.render(
        width: (width + 2 * padding).ceil(),
        height: (height + 2 * padding).ceil(),
        shapeData: [
          RawShapeType.roundedRectangle.shaderIndex,
          width,
          height,
          radiusPx,
          1,
          0,
          0,
          1,
          width / 2,
          height / 2,
          1,
          -1,
        ],
        boundsData: [0, 0, width, height],
        numShapes: 1,
        refractionHeight: settings.effectiveRefractionHeight * deviceScale,
        refractionAmount: settings.effectiveRefractionAmount * deviceScale,
        edgeDistanceRange: settings.effectiveEdgeDistanceRange * deviceScale,
        refractionFitsShape: settings.refractionFitsShape,
        contourExtent: padding,
        offsetX: -padding,
        offsetY: -padding,
        matteScale: matteScale,
      );
      final sigma = settings.frostSigmaAt(
        deviceScale,
        shapeShortSide: size.shortestSide,
      );
      blur = ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: ui.TileMode.mirror,
      );
      _shader
        ..setFloat(2, -padding)
        ..setFloat(3, -padding)
        ..setFloat(4, matte.width.toDouble())
        ..setFloat(5, matte.height.toDouble())
        ..setFloat(34, width / 2)
        ..setFloat(35, height / 2)
        ..setFloat(52, sigma > 0 ? 1 : 0)
        ..setFloat(133, matteScale.toDouble())
        ..setFloat(134, matte.textureWidth.toDouble())
        ..setFloat(135, matte.textureHeight.toDouble())
        ..setFloat(136, 0)
        ..setFloat(137, settings.effectiveRefractionHeight * deviceScale)
        ..setFloat(138, settings.refractionFitsShape ? 1 : 0)
        ..setImageSampler(1, matte.image, filterQuality: ui.FilterQuality.low);
    } catch (_) {
      dispose();
      rethrow;
    }
  }

  static ui.FragmentProgram? _program;

  static bool get isReady => _program != null;

  static Future<void> precache() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    final program = await ui.FragmentProgram.fromAsset(
      ShaderKeys.liquidGlassRender,
    );
    final geometry = await FlutterGpuGeometryRenderer.fromAsset(
      ShaderKeys.gpuGeometryShaderBundle,
    );
    geometry.dispose();
    _program = program;
  }

  final double _deviceScale;
  final ui.FragmentShader _shader;
  final FlutterGpuGeometryRenderer _geometry;
  late final ui.ImageFilter blur;

  ui.ImageFilter liveFilter(Rect pass) {
    final bounds = Rect.fromLTRB(
      pass.left * _deviceScale,
      pass.top * _deviceScale,
      pass.right * _deviceScale,
      pass.bottom * _deviceScale,
    );
    _shader
      ..setFloat(46, 1)
      ..setFloat(47, 0)
      ..setFloat(48, 0)
      ..setFloat(49, 1)
      ..setFloat(50, bounds.left)
      ..setFloat(51, bounds.top)
      ..setFloat(53, bounds.left)
      ..setFloat(54, bounds.top)
      ..setFloat(55, bounds.right)
      ..setFloat(56, bounds.bottom);
    return ui.ImageFilter.shader(_shader);
  }

  void dispose() {
    _shader.dispose();
    _geometry.dispose();
  }
}
