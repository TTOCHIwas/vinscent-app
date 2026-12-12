import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'app_glass_capture.dart';
import 'app_glass_style.dart';

export 'app_glass_style.dart' show AppGlassMaterial;

class AppGlassSurface extends StatelessWidget {
  const AppGlassSurface({
    super.key,
    required this.child,
    this.cornerRadius,
    this.brightness = Brightness.light,
    this.material = AppGlassMaterial.regular,
    this.clipChild = true,
    this.shareBackdrop = false,
    this.useNativeBackdrop = false,
  }) : assert(cornerRadius == null || cornerRadius >= 0);

  static Future<void> precache() => LiquidGlass.precache();

  final Widget child;
  final double? cornerRadius;
  final Brightness brightness;
  final AppGlassMaterial material;
  final bool clipChild;
  final bool shareBackdrop;

  /// Lets the renderer size its own blur pass for a moving surface.
  final bool useNativeBackdrop;

  @override
  Widget build(BuildContext context) {
    final radius = cornerRadius ?? 100;
    final highContrast = MediaQuery.highContrastOf(context);
    final style = AppGlassStyle.resolve(
      brightness: brightness,
      material: material,
    );
    final content = Material(color: Colors.transparent, child: child);
    final surfaceContent = clipChild ? content : const SizedBox.expand();
    final Widget surface;
    if (highContrast) {
      surface = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ColoredBox(color: style.opaqueColor, child: surfaceContent),
      );
    } else {
      final layer = LiquidGlassLayer(
        useBackdropGroup: shareBackdrop,
        settings: style.settings,
        defaultAppearance: style.appearance,
        child: LiquidGlass(
          shape: LiquidRoundedRectangle(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: surfaceContent,
        ),
      );
      surface = !useNativeBackdrop && ImageFilter.isShaderFilterSupported
          ? AppGlassCapture(child: layer)
          : layer;
    }
    if (clipChild) return surface;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: surface),
        content,
      ],
    );
  }
}
