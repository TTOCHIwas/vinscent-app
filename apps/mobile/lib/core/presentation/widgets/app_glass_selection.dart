import 'package:flutter/material.dart';

class AppGlassSelection extends StatelessWidget {
  const AppGlassSelection({
    super.key,
    required this.selected,
    required this.child,
  });

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 120),
    curve: Curves.easeOutCubic,
    margin: const EdgeInsets.all(4),
    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(100),
      gradient: selected
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0x50FFFFFF), Color(0x18FFFFFF), Color(0x28FFFFFF)],
            )
          : null,
      border: Border.all(
        color: selected ? const Color(0x90FFFFFF) : Colors.transparent,
        width: 0.8,
      ),
    ),
    child: child,
  );
}
