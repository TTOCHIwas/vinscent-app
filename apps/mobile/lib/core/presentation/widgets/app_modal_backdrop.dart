import 'package:flutter/foundation.dart' show kDebugMode;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_glass_style.dart';
import 'app_glass_surface.dart';
import 'app_live_modal_glass.dart';
import 'app_modal_glass_filter.dart';

class AppModalGlassSurface extends StatelessWidget {
  const AppModalGlassSurface({
    super.key,
    required this.brightness,
    required this.cornerRadius,
    required this.child,
  });

  final Brightness brightness;
  final double cornerRadius;
  final Widget child;

  static Future<void>? _loadingProgram;

  static Future<void> precache() => _loadingProgram ??= _loadProgram();

  static Future<void> _loadProgram() async {
    try {
      await AppModalGlassFilter.precache();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Modal glass shader unavailable: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (AppModalGlassFilter.isReady && !MediaQuery.highContrastOf(context)) {
      final view = View.of(context);
      return AppLiveModalGlass(
        style: AppGlassStyle.resolve(brightness: brightness),
        radius: cornerRadius,
        viewport: view.physicalSize / view.devicePixelRatio,
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        animation: ModalRoute.of(context)?.animation,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(cornerRadius),
          child: Material(color: Colors.transparent, child: child),
        ),
      );
    }
    return AppGlassSurface(
      useNativeBackdrop: true,
      brightness: brightness,
      cornerRadius: cornerRadius,
      child: child,
    );
  }
}
