// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class AppControlSurface extends StatelessWidget {
  const AppControlSurface({
    super.key,
    required this.child,
    this.cornerRadius = 100,
  });

  final Widget child;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) => Material(
    color: MediaQuery.highContrastOf(context)
        ? const Color(0xFF191919)
        : const Color(0x99191919),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(cornerRadius),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
