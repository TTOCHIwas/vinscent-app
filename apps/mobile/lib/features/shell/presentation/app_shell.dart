import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/presentation/layout/app_landscape_layout.dart';
import '../../../core/presentation/layout/app_trailing_navigation_scope.dart';
import '../../../core/presentation/widgets/app_keyboard_accessory.dart'
    show AppKeyboardVisibility;
import '../application/app_attention_summary.dart';
import '../application/shell_navigation_guard.dart';
import 'widgets/app_bottom_bar.dart';
import 'widgets/shell_floating_dock_scope.dart';
import 'widgets/shell_bottom_bar_visibility_notification.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.location,
    this.navigationShell,
    this.navigationShellKey,
    this.selectedIndex,
    this.showHomeAttention = false,
    this.showCalendarAttention = false,
    this.showAiAttention = false,
    this.observeAttention = false,
    this.rootBackHandledByChild = false,
  });

  static const topMinHeight = 56.0;
  static const headerHeight = 56.0;
  static const bottomBarHeight = 90.0;
  static const bottomBarMotionDuration = Duration(milliseconds: 180);
  static const bottomBarMotionCurve = Cubic(0.22, 0.25, 0, 1);

  final Widget child;
  final String location;
  final StatefulNavigationShell? navigationShell;
  final GlobalKey<StatefulNavigationShellState>? navigationShellKey;
  final int? selectedIndex;
  final bool showHomeAttention;
  final bool showCalendarAttention;
  final bool showAiAttention;
  final bool observeAttention;
  final bool rootBackHandledByChild;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();

  bool get _hidesBottomBar {
    return location.startsWith('/home/recordings/create/') ||
        (location.startsWith('/home/recordings/') &&
            location.endsWith('/artwork')) ||
        location.startsWith('/calendar/event') ||
        location == '/home/question/edit' ||
        location == '/settings/character';
  }
}

class _AppShellState extends ConsumerState<AppShell> {
  static const _minimumPageBodyHeight = 180.0;
  static const _pageBodyVerticalPadding = 40.0;
  bool _isBottomBarRequestedHidden = false;
  final _trailingNavigationLink = LayerLink();

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final isSettings =
        widget.location == '/settings' ||
        widget.location.startsWith('/settings/');
    final showBottomBar = !widget._hidesBottomBar;
    final landscape =
        AppLandscapeLayout.of(context).isLandscape ||
        (widget.location == '/home' &&
            media.displayFeatures.any(
              (feature) =>
                  feature.type == ui.DisplayFeatureType.hinge ||
                  (feature.type == ui.DisplayFeatureType.fold &&
                      feature.state ==
                          ui.DisplayFeatureState.postureHalfOpened),
            ));
    final useFloatingDock = landscape;
    final keyboardVisible = media.viewInsets.bottom > 0;
    final animateKeyboard =
        widget.location == '/ai' && !media.disableAnimations;
    final dockExtent = AppBottomBar.layoutHeightFor(
      height: AppShell.bottomBarHeight,
      platform: Theme.of(context).platform,
      bottomInset: media.viewPadding.bottom,
    );
    final dockFade = animateKeyboard
        ? (media.viewInsets.bottom / dockExtent).clamp(0.0, 1.0)
        : 0.0;
    final dockOffstage =
        !showBottomBar || (animateKeyboard ? dockFade == 1 : keyboardVisible);
    final isBottomBarHidden =
        !useFloatingDock &&
        showBottomBar &&
        widget.location == '/calendar' &&
        _isBottomBarRequestedHidden;
    final canPop =
        GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();
    Widget buildBottomBarContent(AppAttentionSummary? attention) {
      return IgnorePointer(
        ignoring: isBottomBarHidden || keyboardVisible,
        child: ExcludeSemantics(
          excluding: isBottomBarHidden || keyboardVisible,
          child: Opacity(
            opacity: 1 - dockFade,
            child: AppBottomBar(
              vertical: useFloatingDock,
              height: AppShell.bottomBarHeight,
              currentLocation: widget.location,
              selectedIndex: widget.selectedIndex,
              showHomeAttention:
                  attention?.hasHomeAttention ?? widget.showHomeAttention,
              showCalendarAttention:
                  attention?.hasCalendarAttention ??
                  widget.showCalendarAttention,
              showAiAttention:
                  attention?.hasAiAttention ?? widget.showAiAttention,
              onHomePressed: () => _openBranch(context, 0, '/home'),
              onCalendarPressed: () => _openBranch(context, 1, '/calendar'),
              onAiPressed: () => _openBranch(context, 2, '/ai'),
            ),
          ),
        ),
      );
    }

    final bottomNavigationBar = !showBottomBar || useFloatingDock
        ? null
        : AnimatedSlide(
            key: const Key('shell-bottom-bar-motion'),
            offset: isBottomBarHidden ? const Offset(0, 1) : Offset.zero,
            duration: AppShell.bottomBarMotionDuration,
            curve: AppShell.bottomBarMotionCurve,
            child: Offstage(
              offstage: dockOffstage,
              child: widget.observeAttention
                  ? Consumer(
                      builder: (context, ref, child) => buildBottomBarContent(
                        ref.watch(appAttentionSummaryProvider),
                      ),
                    )
                  : buildBottomBarContent(null),
            ),
          );

    return PopScope(
      canPop: canPop || widget.location == '/home',
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop &&
            !canPop &&
            widget.location != '/home' &&
            !widget.rootBackHandledByChild) {
          if (await ref
                  .read(shellNavigationGuardProvider)
                  .allows(widget.location) &&
              context.mounted) {
            context.go('/home');
          }
        }
      },
      child: Scaffold(
        backgroundColor: isSettings && widget.location != '/settings/character'
            ? AppColors.settingsBackground
            : AppColors.background,
        extendBody: showBottomBar && !useFloatingDock,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final navigationRect = landscape
                ? ShellFloatingDockLayout.rectFor(
                    media,
                    Size(
                      constraints.maxWidth,
                      constraints.maxHeight + media.viewInsets.bottom,
                    ),
                    topClearance: topInset + AppShell.headerHeight,
                  )
                : Rect.zero;
            final floatingDockSlotRect = useFloatingDock
                ? ShellFloatingDockLayout.rectFor(
                    media,
                    Size(
                      constraints.maxWidth,
                      constraints.maxHeight + media.viewInsets.bottom,
                    ),
                    topClearance: topInset + AppShell.headerHeight,
                    reservedAbove: 60,
                  )
                : Rect.zero;
            final floatingDockRect = dockOffstage
                ? Rect.zero
                : floatingDockSlotRect;
            final dockRect = useFloatingDock && !dockOffstage
                ? floatingDockSlotRect.isEmpty
                      ? navigationRect
                      : floatingDockSlotRect
                : Rect.zero;
            final standaloneBack = landscape && dockRect.isEmpty
                ? ShellFloatingDockLayout.rectFor(
                    media.copyWith(
                      padding: media.padding.copyWith(
                        bottom:
                            media.padding.bottom +
                            (media.viewInsets.bottom > 0 ? 48 : 0),
                      ),
                    ),
                    constraints.biggest,
                    topClearance: topInset + AppShell.headerHeight,
                    extent: 48,
                  )
                : Rect.zero;
            final standaloneClearance = standaloneBack.isEmpty
                ? 0.0
                : constraints.maxHeight -
                      standaloneBack.top +
                      ShellFloatingDockLayout.margin;
            final canUseStandalone =
                !standaloneBack.isEmpty &&
                constraints.maxHeight -
                        topInset -
                        media.padding.bottom -
                        AppShell.headerHeight -
                        _pageBodyVerticalPadding -
                        standaloneClearance >=
                    _minimumPageBodyHeight;
            final headerFallback =
                landscape &&
                floatingDockRect.isEmpty &&
                !canUseStandalone &&
                !navigationRect.isEmpty;
            final backRect =
                const ['/home', '/calendar', '/ai'].contains(widget.location)
                ? Rect.zero
                : !floatingDockRect.isEmpty
                ? Rect.fromLTWH(
                    floatingDockRect.center.dx - 24,
                    floatingDockRect.top - 60,
                    48,
                    48,
                  )
                : canUseStandalone
                ? Rect.fromCenter(
                    center: standaloneBack.center,
                    width: 48,
                    height: 48,
                  )
                : headerFallback
                ? Rect.fromLTWH(
                    navigationRect.center.dx - 24,
                    topInset + 4,
                    48,
                    48,
                  )
                : Rect.zero;
            final controlsRect = headerFallback || backRect.isEmpty
                ? dockRect
                : dockRect.isEmpty
                ? backRect
                : backRect.expandToInclude(dockRect);
            final bottomClearance = controlsRect.isEmpty
                ? 0.0
                : constraints.maxHeight -
                      controlsRect.top +
                      ShellFloatingDockLayout.margin;
            final body =
                NotificationListener<ShellBottomBarVisibilityNotification>(
                  onNotification: _handleBottomBarVisibilityNotification,
                  child: AppKeyboardVisibility(
                    isVisible: media.viewInsets.bottom > 0,
                    bottomInset: animateKeyboard
                        ? media.viewInsets.bottom
                        : null,
                    child: landscape
                        ? SafeArea(
                            top: false,
                            bottom: false,
                            child: Padding(
                              padding: EdgeInsets.only(top: topInset),
                              child: widget.child,
                            ),
                          )
                        : Column(
                            children: [
                              SizedBox(
                                height: isSettings
                                    ? topInset
                                    : math.max(AppShell.topMinHeight, topInset),
                              ),
                              Expanded(child: widget.child),
                            ],
                          ),
                  ),
                );
            return AppTrailingNavigationScope(
              globalAxisX: navigationRect.isEmpty
                  ? null
                  : navigationRect.center.dx,
              anchorLink: _trailingNavigationLink,
              backRect: backRect,
              headerFallback: headerFallback,
              headerTrailingClearance: headerFallback
                  ? math.max(
                      0,
                      constraints.maxWidth -
                          media.padding.right -
                          backRect.left +
                          12,
                    )
                  : 0,
              standaloneBottomClearance:
                  !headerFallback && dockRect.isEmpty && !backRect.isEmpty
                  ? bottomClearance
                  : 0,
              child: ShellFloatingDockScope(
                horizontalClearance: MediaQuery.paddingOf(context).bottom,
                bottomClearance: bottomClearance,
                trailingClearance: controlsRect.isEmpty
                    ? 0
                    : (1 - dockFade) *
                          (constraints.maxWidth -
                              controlsRect.left +
                              ShellFloatingDockLayout.margin),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (!backRect.isEmpty)
                      Positioned.fromRect(
                        rect: backRect,
                        child: CompositedTransformTarget(
                          link: _trailingNavigationLink,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    KeyedSubtree(
                      key: const Key('shell-page-body'),
                      child: body,
                    ),
                    if (showBottomBar &&
                        useFloatingDock &&
                        !(floatingDockSlotRect.isEmpty &&
                            navigationRect.isEmpty))
                      Positioned.fromRect(
                        key: const Key('shell-floating-dock-slot'),
                        rect: floatingDockSlotRect.isEmpty
                            ? navigationRect
                            : floatingDockSlotRect,
                        child: Offstage(
                          offstage: dockOffstage,
                          child: ClipRect(
                            key: const Key('shell-floating-dock'),
                            child: SingleChildScrollView(
                              child: widget.observeAttention
                                  ? Consumer(
                                      builder: (context, ref, _) =>
                                          buildBottomBarContent(
                                            ref.watch(
                                              appAttentionSummaryProvider,
                                            ),
                                          ),
                                    )
                                  : buildBottomBarContent(null),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        bottomNavigationBar: bottomNavigationBar,
      ),
    );
  }

  bool _handleBottomBarVisibilityNotification(
    ShellBottomBarVisibilityNotification notification,
  ) {
    if (notification.location != '/calendar') return true;
    if (_isBottomBarRequestedHidden == notification.isHidden) {
      return true;
    }
    setState(() {
      _isBottomBarRequestedHidden = notification.isHidden;
    });
    return true;
  }

  Future<void> _openBranch(
    BuildContext context,
    int index,
    String location,
  ) async {
    if (!await ref.read(shellNavigationGuardProvider).allows(widget.location) ||
        !context.mounted) {
      return;
    }
    final shell = widget.navigationShell;
    final shellState = widget.navigationShellKey?.currentState;
    if (shellState != null) {
      shellState.goBranch(
        index,
        initialLocation: index == 0 || shellState.widget.currentIndex == index,
      );
      return;
    }
    if (shell == null) {
      context.go(location);
      return;
    }

    shell.goBranch(
      index,
      initialLocation: index == 0 || shell.currentIndex == index,
    );
  }
}
