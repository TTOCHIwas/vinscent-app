import 'dart:ui';

import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

enum AppGlassMaterial { regular, clear }

class AppGlassStyle {
  const AppGlassStyle._({
    required this.settings,
    required this.appearance,
    required this.opaqueColor,
    required this.fallbackColor,
  });

  static final _light = _regular(Brightness.light);
  static final _dark = _regular(Brightness.dark);
  static final _clearLight = _clear(Brightness.light);
  static final _clearDark = _clear(Brightness.dark);

  static AppGlassStyle resolve({
    required Brightness brightness,
    AppGlassMaterial material = AppGlassMaterial.regular,
  }) => switch ((material, brightness)) {
    (AppGlassMaterial.regular, Brightness.light) => _light,
    (AppGlassMaterial.regular, Brightness.dark) => _dark,
    (AppGlassMaterial.clear, Brightness.light) => _clearLight,
    (AppGlassMaterial.clear, Brightness.dark) => _clearDark,
  };

  static AppGlassStyle _regular(Brightness brightness) => AppGlassStyle._(
    settings: LiquidGlassSettings.ios27Regular(brightness: brightness),
    appearance: LiquidGlassAppearance.ios27Regular(brightness: brightness),
    opaqueColor: _opaqueColor(brightness),
    fallbackColor: _fallbackColor(brightness),
  );

  static AppGlassStyle _clear(Brightness brightness) => AppGlassStyle._(
    settings: LiquidGlassSettings.ios27Clear(),
    appearance: const LiquidGlassAppearance.ios27Clear(),
    opaqueColor: _opaqueColor(brightness),
    fallbackColor: _fallbackColor(brightness),
  );

  static Color _opaqueColor(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF202024)
      : const Color(0xFFFFFFFF);

  static Color _fallbackColor(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF202024)
      : const Color(0xFAF6F6F9);

  final LiquidGlassSettings settings;
  final LiquidGlassAppearance appearance;
  final Color opaqueColor;
  final Color fallbackColor;
}
