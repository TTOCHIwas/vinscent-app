import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'app_glass_capture.dart';

enum AppGlassMaterial { regular, clear }

class AppGlassSurface extends StatelessWidget {
  const AppGlassSurface({
    super.key,
    required this.child,
    this.cornerRadius,
    this.brightness = Brightness.light,
    this.material = AppGlassMaterial.regular,
    this.clipChild = true,
    this.shareBackdrop = false,
  }) : assert(cornerRadius == null || cornerRadius >= 0);

  static Future<void> precache() => LiquidGlass.precache();

  final Widget child;
  final double? cornerRadius;
  final Brightness brightness;
  final AppGlassMaterial material;
  final bool clipChild;
  final bool shareBackdrop;

  @override
  Widget build(BuildContext context) {
    final radius = cornerRadius ?? 100;
    final highContrast = MediaQuery.highContrastOf(context);
    final content = Material(color: Colors.transparent, child: child);
    final surfaceContent = clipChild ? content : const SizedBox.expand();
    final Widget surface;
    if (highContrast) {
      surface = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ColoredBox(
          color: brightness == Brightness.dark
              ? const Color(0xFF202024)
              : Colors.white,
          child: surfaceContent,
        ),
      );
    } else {
      final clear = material == AppGlassMaterial.clear;
      final layer = LiquidGlassLayer(
        useBackdropGroup: shareBackdrop,
        settings: clear
            ? LiquidGlassSettings.ios27Clear()
            : LiquidGlassSettings.ios27Regular(brightness: brightness),
        defaultAppearance: clear
            ? const LiquidGlassAppearance.ios27Clear()
            : LiquidGlassAppearance.ios27Regular(brightness: brightness),
        child: LiquidGlass(
          shape: LiquidRoundedRectangle(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: surfaceContent,
        ),
      );
      surface = ImageFilter.isShaderFilterSupported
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
