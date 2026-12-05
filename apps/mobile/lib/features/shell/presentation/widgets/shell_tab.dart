// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/presentation/widgets/app_attention_indicator.dart';

class ShellTab extends StatefulWidget {
  const ShellTab({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onPressed,
    this.showAttentionIndicator = false,
    this.attentionIndicatorKey,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onPressed;
  final bool showAttentionIndicator;
  final Key? attentionIndicatorKey;

  @override
  State<ShellTab> createState() => _ShellTabState();
}

class _ShellTabState extends State<ShellTab> {
  static const _feedbackInset = 8.0;
  static const _feedbackRadius = 24.0;
  static const _feedbackDuration = Duration(milliseconds: 120);

  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final duration = reducedMotion ? Duration.zero : _feedbackDuration;
    return Semantics(
      container: true,
      button: true,
      selected: widget.isSelected,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        excludeFromSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onPressed,
            statesController: _states,
            borderRadius: BorderRadius.circular(32),
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            splashFactory: NoSplash.splashFactory,
            child: SizedBox.expand(
              child: Padding(
                padding: const EdgeInsets.all(_feedbackInset),
                child: ValueListenableBuilder<Set<WidgetState>>(
                  valueListenable: _states,
                  builder: (context, states, child) {
                    final pressed = states.contains(WidgetState.pressed);
                    final highlighted =
                        pressed ||
                        states.contains(WidgetState.focused) ||
                        states.contains(WidgetState.hovered);
                    return AnimatedScale(
                      scale: pressed && !reducedMotion ? 0.94 : 1,
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: AnimatedContainer(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          color: highlighted
                              ? const Color(0x18171717)
                              : Colors.transparent,
                          gradient: highlighted && !highContrast
                              ? const RadialGradient(
                                  center: Alignment(-0.5, -0.65),
                                  radius: 1.2,
                                  colors: [
                                    Color(0xE6FFFFFF),
                                    Color(0x20171717),
                                    Color(0x0FFFFFFF),
                                  ],
                                  stops: [0, 0.52, 1],
                                )
                              : null,
                          border: Border.all(
                            color: highlighted
                                ? highContrast
                                      ? AppColors.textMuted
                                      : const Color(0x80FFFFFF)
                                : Colors.transparent,
                            width: 0.7,
                          ),
                          borderRadius: BorderRadius.circular(_feedbackRadius),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: Center(
                    child: AppAttentionIndicator(
                      key: widget.attentionIndicatorKey,
                      isVisible: widget.showAttentionIndicator,
                      semanticsLabel: '${widget.label}에 새 항목 있음',
                      offset: const Offset(3, -3),
                      child: Icon(
                        widget.icon,
                        size: 24,
                        color: widget.isSelected
                            ? AppColors.shellBottomBarIconSelected
                            : AppColors.shellBottomBarIconIdle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
