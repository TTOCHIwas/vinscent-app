import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_glass_surface.dart';
import 'shell_tab.dart';
import 'shell_floating_dock_scope.dart';

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.height,
    required this.currentLocation,
    required this.onHomePressed,
    required this.onCalendarPressed,
    required this.onAiPressed,
    this.showHomeAttention = false,
    this.showCalendarAttention = false,
    this.showAiAttention = false,
    this.vertical = false,
    this.selectedIndex,
  });

  static const _baseBottomGap = 18.0;

  final double height;
  final String currentLocation;
  final VoidCallback onHomePressed;
  final VoidCallback onCalendarPressed;
  final VoidCallback onAiPressed;
  final bool showHomeAttention;
  final bool showCalendarAttention;
  final bool showAiAttention;
  final bool vertical;
  final int? selectedIndex;

  static double bottomGapFor({
    required TargetPlatform platform,
    required double bottomInset,
  }) {
    if (platform == TargetPlatform.iOS) {
      return math.max(_baseBottomGap, bottomInset);
    }
    return _baseBottomGap + bottomInset;
  }

  static double layoutHeightFor({
    required double height,
    required TargetPlatform platform,
    required double bottomInset,
  }) {
    return height -
        _baseBottomGap +
        bottomGapFor(platform: platform, bottomInset: bottomInset);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final platform = Theme.of(context).platform;
    final bottomGap = bottomGapFor(
      platform: platform,
      bottomInset: bottomInset,
    );

    return SizedBox(
      height: vertical
          ? ShellFloatingDockLayout.height
          : layoutHeightFor(
              height: height,
              platform: platform,
              bottomInset: bottomInset,
            ),
      width: vertical ? ShellFloatingDockLayout.width : double.infinity,
      child: Padding(
        padding: vertical
            ? const EdgeInsets.all(6)
            : EdgeInsets.fromLTRB(18, 8, 18, bottomGap),
        child: AppGlassSurface(
          child: Padding(
            padding: vertical
                ? const EdgeInsets.symmetric(vertical: 8)
                : const EdgeInsets.symmetric(horizontal: 8),
            child: Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: ShellTab(
                    label: '\ud648',
                    icon: Icons.home_rounded,
                    isSelected: selectedIndex == null
                        ? currentLocation.startsWith('/home')
                        : selectedIndex == 0,
                    showAttentionIndicator: showHomeAttention,
                    attentionIndicatorKey: const Key(
                      'shell-tab-home-attention',
                    ),
                    onPressed: onHomePressed,
                  ),
                ),
                Expanded(
                  child: ShellTab(
                    label: '\ub2ec\ub825',
                    icon: Icons.calendar_today_rounded,
                    isSelected: selectedIndex == null
                        ? currentLocation.startsWith('/calendar')
                        : selectedIndex == 1,
                    showAttentionIndicator: showCalendarAttention,
                    attentionIndicatorKey: const Key(
                      'shell-tab-calendar-attention',
                    ),
                    onPressed: onCalendarPressed,
                  ),
                ),
                Expanded(
                  child: ShellTab(
                    label: 'AI',
                    icon: Icons.auto_awesome_rounded,
                    isSelected: selectedIndex == null
                        ? currentLocation.startsWith('/ai') ||
                              currentLocation == '/monthly' ||
                              currentLocation.startsWith('/monthly/')
                        : selectedIndex == 2,
                    showAttentionIndicator: showAiAttention,
                    attentionIndicatorKey: const Key('shell-tab-ai-attention'),
                    onPressed: onAiPressed,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
