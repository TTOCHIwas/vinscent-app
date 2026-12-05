// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class StoryCardCameraGrid extends StatelessWidget {
  const StoryCardCameraGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: CustomPaint(painter: _ThirdsGridPainter()),
    );
  }
}

class _ThirdsGridPainter extends CustomPainter {
  const _ThirdsGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final shadow = Paint()
      ..color = const Color(0x55000000)
      ..strokeWidth = 2;
    final line = Paint()
      ..color = const Color(0xB3FFFFFF)
      ..strokeWidth = 0.75;
    for (final paint in [shadow, line]) {
      for (var index = 1; index < 3; index++) {
        final x = size.width * index / 3;
        final y = size.height * index / 3;
        canvas
          ..drawLine(Offset(x, 0), Offset(x, size.height), paint)
          ..drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ThirdsGridPainter oldDelegate) => false;
}
