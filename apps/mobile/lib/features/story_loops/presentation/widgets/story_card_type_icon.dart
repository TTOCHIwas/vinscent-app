// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../data/story_card_type.dart';

class StoryCardTypeIcon extends StatelessWidget {
  const StoryCardTypeIcon({
    super.key,
    required this.type,
    this.size = 24,
    this.color = Colors.white,
    this.outlined = false,
  });

  final StoryCardType type;
  final double size;
  final bool outlined;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * type.canvasAspectRatio,
      height: size,
      child: CustomPaint(
        painter: StoryCardTypeIconPainter(
          type: type,
          color: color,
          outlined: outlined,
        ),
      ),
    );
  }
}

class StoryCardTypeIconPainter extends CustomPainter {
  const StoryCardTypeIconPainter({
    required this.type,
    required this.color,
    this.outlined = false,
  });

  final bool outlined;
  final StoryCardType type;
  final Color color;
  Color get fillColor => color;
  double get cornerRadius => 1;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = outlined
        ? 2.0
        : (size.shortestSide * 0.07).clamp(1.0, 1.8);
    final outer = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, Radius.circular(cornerRadius)),
      stroke,
    );

    if (type == StoryCardType.fullBleed) {
      return;
    }

    if (outlined) {
      void divider(double fraction) {
        final y = outer.top + outer.height * fraction;
        canvas.drawLine(Offset(outer.left, y), Offset(outer.right, y), stroke);
      }

      switch (type) {
        case StoryCardType.polaroid:
          divider(0.75);
        case StoryCardType.fourCutGrid:
          divider(0.5);
          canvas.drawLine(outer.topCenter, outer.bottomCenter, stroke);
        case StoryCardType.fourCutStrip:
          for (var row = 1; row < 4; row++) {
            divider(row / 4);
          }
        case StoryCardType.fullBleed:
          break;
      }
      return;
    }

    final layout = StoryCardLayout.fromSize(type: type, size: outer.size);
    final fill = Paint()..color = color;
    const cellRadius = Radius.circular(1);

    final photoInset = (size.shortestSide * 0.015).clamp(0.15, 0.35);
    for (final photoRect in layout.photoRects) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          photoRect.shift(outer.topLeft).deflate(photoInset),
          cellRadius,
        ),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StoryCardTypeIconPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.color != color ||
        oldDelegate.outlined != outlined;
  }
}
