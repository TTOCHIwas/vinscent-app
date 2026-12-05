// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_loading_indicator.dart';

enum AppMediaRevealMotion { scale, slideFromLeft, slideFromRight }

class AppMediaReveal extends StatefulWidget {
  const AppMediaReveal({
    super.key,
    required this.ready,
    required this.child,
    this.synchronous = false,
    this.loadingBuilder,
    this.motion = AppMediaRevealMotion.scale,
    this.animate = true,
  });

  final bool ready;
  final bool synchronous;
  final Widget child;
  final WidgetBuilder? loadingBuilder;
  final AppMediaRevealMotion motion;
  final bool animate;

  @override
  State<AppMediaReveal> createState() => _AppMediaRevealState();
}

class _AppMediaRevealState extends State<AppMediaReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.88,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  late final Animation<Offset> _slide = _horizontalSlide(1);
  late final Animation<Offset> _slideLeft = _horizontalSlide(-1);

  Animation<Offset> _horizontalSlide(double direction) => Tween<Offset>(
    begin: Offset(direction, 0),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(AppMediaReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ready != widget.ready ||
        oldWidget.synchronous != widget.synchronous ||
        oldWidget.animate != widget.animate) {
      _update();
    }
  }

  void _update() {
    if (!widget.ready) {
      _controller.value = 0;
    } else if (!widget.animate ||
        widget.synchronous ||
        MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.ready) {
      if (widget.loadingBuilder case final builder?) return builder(context);
      return const Center(
        child: SizedBox.square(
          dimension: 18,
          child: AppLoadingIndicator(radius: 8),
        ),
      );
    }
    return switch (widget.motion) {
      AppMediaRevealMotion.scale => ScaleTransition(
        scale: _scale,
        child: widget.child,
      ),
      AppMediaRevealMotion.slideFromRight => SlideTransition(
        position: _slide,
        child: widget.child,
      ),
      AppMediaRevealMotion.slideFromLeft => SlideTransition(
        position: _slideLeft,
        child: widget.child,
      ),
    };
  }
}
