// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../layout/app_trailing_navigation_scope.dart';
import 'app_glass_surface.dart';

class AppTrailingNavigation extends StatefulWidget {
  const AppTrailingNavigation({
    super.key,
    required this.navigation,
    required this.child,
  });

  final Widget navigation;
  final Widget child;

  static bool canFloatOf(BuildContext context) {
    final scope = AppTrailingNavigationScope.maybeOf(context);
    return scope?.anchorLink != null &&
        scope?.headerFallback == false &&
        scope?.backRect.isEmpty == false &&
        Overlay.maybeOf(context) != null;
  }

  @override
  State<AppTrailingNavigation> createState() => _AppTrailingNavigationState();
}

class _AppTrailingNavigationState extends State<AppTrailingNavigation> {
  late final _controller = OverlayPortalController()..show();
  bool _active = false;
  bool _showScheduled = false;

  @override
  Widget build(BuildContext context) {
    final scope = AppTrailingNavigationScope.maybeOf(context);
    final link = scope?.anchorLink;
    _active =
        link != null &&
        scope?.backRect.isEmpty == false &&
        Overlay.maybeOf(context) != null &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    if (!_active) {
      return widget.child;
    }
    if (!_controller.isShowing && !_showScheduled) {
      // 포털을 탭 전환 후 다시 연결하면 표시 상태도 복원한다.
      _showScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showScheduled = false;
        if (mounted && _active && !_controller.isShowing) _controller.show();
      });
    }
    return OverlayPortal(
      controller: _controller,
      overlayChildBuilder: (context) => Positioned.fill(
        child: CompositedTransformFollower(
          link: link!,
          showWhenUnlinked: false,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox.square(
              dimension: 48,
              child: AppGlassSurface(child: widget.navigation),
            ),
          ),
        ),
      ),
      child: widget.child,
    );
  }
}
