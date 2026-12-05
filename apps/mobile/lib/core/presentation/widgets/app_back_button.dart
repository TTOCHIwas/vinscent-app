// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    required this.onPressed,
    this.color,
    this.buttonSize = 48,
    this.tooltip = '뒤로가기',
    this.shadows,
  });

  final VoidCallback? onPressed;
  final Color? color;
  final double buttonSize;
  final String tooltip;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final iconColor =
        color ?? IconTheme.of(context).color ?? AppColors.textPrimary;

    return IconButton(
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: buttonSize,
        height: buttonSize,
      ),
      tooltip: tooltip,
      iconSize: 24,
      color: iconColor,
      icon: Icon(Icons.chevron_left_rounded, shadows: shadows),
    );
  }
}
