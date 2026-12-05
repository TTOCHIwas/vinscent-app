// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'app_glass_surface.dart';

class AppGlassSelection extends StatefulWidget {
  const AppGlassSelection({
    super.key,
    required this.selectedIndex,
    required this.children,
    this.axis = Axis.horizontal,
    this.spacing = 0,
  }) : assert(children.length > 0),
       assert(
         selectedIndex == null ||
             (selectedIndex >= 0 && selectedIndex < children.length),
       ),
       assert(spacing >= 0 && spacing < double.infinity);

  final int? selectedIndex;
  final List<Widget> children;
  final Axis axis;
  final double spacing;

  @override
  State<AppGlassSelection> createState() => _AppGlassSelectionState();
}

class _AppGlassSelectionState extends State<AppGlassSelection>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 500,
    damping: 36,
  );
  late final AnimationController _position;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _position = AnimationController.unbounded(
      vsync: this,
      value: widget.selectedIndex?.toDouble() ?? 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _position.value = widget.selectedIndex?.toDouble() ?? _position.value;
    }
  }

  @override
  void didUpdateWidget(AppGlassSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.selectedIndex;
    if (index == null) {
      _position.stop();
    } else if (oldWidget.selectedIndex == null ||
        oldWidget.axis != widget.axis ||
        oldWidget.children.length != widget.children.length ||
        _reduceMotion) {
      _position.value = index.toDouble();
    } else if (oldWidget.selectedIndex != widget.selectedIndex) {
      _position.animateWith(
        SpringSimulation(
          _spring,
          _position.value,
          index.toDouble(),
          _position.velocity,
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final horizontal = widget.axis == Axis.horizontal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final extent =
              ((horizontal ? constraints.maxWidth : constraints.maxHeight) +
                  widget.spacing) /
              widget.children.length;
          return Stack(
            children: [
              if (widget.selectedIndex != null)
                AnimatedBuilder(
                  animation: _position,
                  child: IgnorePointer(
                    child: AppGlassSurface(
                      key: const ValueKey('app-glass-selection-indicator'),
                      brightness: Brightness.dark,
                      material: AppGlassMaterial.clear,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  builder: (context, child) {
                    final position = _position.value * extent;
                    return Positioned(
                      left: horizontal
                          ? rtl
                                ? constraints.maxWidth -
                                      (extent - widget.spacing) -
                                      position
                                : position
                          : 0,
                      top: horizontal ? 0 : position,
                      width: horizontal
                          ? extent - widget.spacing
                          : constraints.maxWidth,
                      height: horizontal
                          ? constraints.maxHeight
                          : extent - widget.spacing,
                      child: child!,
                    );
                  },
                ),
              Flex(
                direction: widget.axis,
                children: [
                  for (
                    var index = 0;
                    index < widget.children.length;
                    index++
                  ) ...[
                    if (index > 0)
                      SizedBox(
                        width: horizontal ? widget.spacing : 0,
                        height: horizontal ? 0 : widget.spacing,
                      ),
                    Expanded(child: widget.children[index]),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class AppGlassSelectionButton extends StatelessWidget {
  const AppGlassSelectionButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    enabled: onPressed != null,
    label: label,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(100),
      splashFactory: NoSplash.splashFactory,
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.hovered)) {
          return const Color(0x1AFFFFFF);
        }
        return Colors.transparent;
      }),
      child: ExcludeSemantics(child: child),
    ),
  );
}
