import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'app_glass_surface.dart';
import 'app_modal_style.dart';
import '../navigation/app_presentation_anchor.dart';

Future<T?> showAppGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool useRootNavigator = true,
  bool useSafeArea = true,
  bool isScrollControlled = true,
  Brightness brightness = Brightness.light,
  BoxConstraints? constraints,
  Offset? anchorPoint,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: useRootNavigator,
  useSafeArea: useSafeArea,
  isScrollControlled: isScrollControlled,
  anchorPoint: anchorPoint ?? appPresentationAnchor(context),
  constraints: BoxConstraints(
    minWidth: math.min(constraints?.minWidth ?? 0, AppModalStyle.sheetMaxWidth),
    maxWidth: math.min(
      constraints?.maxWidth ?? double.infinity,
      AppModalStyle.sheetMaxWidth,
    ),
    minHeight: constraints?.minHeight ?? 0,
    maxHeight: constraints?.maxHeight ?? double.infinity,
  ),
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
        AppModalStyle.sheetMargin,
        0,
        AppModalStyle.sheetMargin,
        math.max(AppModalStyle.sheetMargin, media.viewPadding.bottom) +
            media.viewInsets.bottom,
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
          child: SizedBox(
            width: double.infinity,
            child: AppGlassSurface(
              brightness: brightness,
              cornerRadius: AppModalStyle.cornerRadius,
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    );
  },
);
