import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'app_glass_surface.dart';

Future<T?> showAppGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = true,
  bool useSafeArea = true,
  bool isScrollControlled = true,
  Brightness brightness = Brightness.light,
  BoxConstraints? constraints,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: useRootNavigator,
  useSafeArea: useSafeArea,
  isScrollControlled: isScrollControlled,
  constraints: constraints,
  backgroundColor: Colors.transparent,
  elevation: 0,
  builder: (context) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    return AnimatedPadding(
      duration: media.disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(
        12,
        0,
        12,
        math.max(12, media.viewPadding.bottom) + media.viewInsets.bottom,
      ),
      child: MediaQuery(
        data: media.copyWith(
          padding: media.padding.copyWith(bottom: 0),
          viewPadding: media.viewPadding.copyWith(bottom: 0),
          viewInsets: media.viewInsets.copyWith(bottom: 0),
        ),
        child: Theme(
          data: theme.brightness == brightness
              ? theme
              : brightness == Brightness.dark
              ? AppTheme.dark
              : AppTheme.light,
          child: AppGlassSurface(
            brightness: brightness,
            cornerRadius: 28,
            child: Builder(builder: builder),
          ),
        ),
      ),
    );
  },
);
