// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../data/calendar_cell_preview_mode.dart';

class CalendarCellPreviewModeThumbnail extends StatelessWidget {
  const CalendarCellPreviewModeThumbnail({super.key, required this.mode});

  final CalendarCellPreviewMode mode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox.square(
      key: ValueKey('calendar-cell-preview-thumbnail-${mode.storageValue}'),
      dimension: 68,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: CustomPaint(
          painter: _PreviewPainter(
            mode: mode,
            foreground: colors.onSurface,
            muted: colors.onSurfaceVariant,
            surface: colors.surface,
          ),
        ),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  const _PreviewPainter({
    required this.mode,
    required this.foreground,
    required this.muted,
    required this.surface,
  });
  final CalendarCellPreviewMode mode;
  final Color foreground;
  final Color muted;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 68, size.height / 68);
    final date = TextPainter(
      text: TextSpan(
        text: '12',
        style: TextStyle(
          color: foreground,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    date.paint(canvas, Offset((68 - date.width) / 2, 7));
    date.dispose();
    if (mode.includesCards) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          17,
          mode.includesEvents ? 24 : 27,
          34,
          mode.includesEvents ? 21 : 28,
        ),
        const Radius.circular(3),
      );
      canvas.drawRRect(rect, Paint()..color = surface);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = muted
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      final bounds = rect.outerRect.deflate(5);
      final line = Paint()
        ..color = muted
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(bounds.left, bounds.bottom - 2),
        Offset(bounds.center.dx - 1, bounds.center.dy),
        line,
      );
      canvas.drawLine(
        Offset(bounds.center.dx - 1, bounds.center.dy),
        Offset(bounds.right, bounds.bottom - 2),
        line,
      );
    }
    if (mode.includesEvents) {
      final start = mode.includesCards ? 54.0 : 32.0;
      for (var i = 0; i < (mode.includesCards ? 1 : 2); i++) {
        final y = start + i * 12;
        canvas.drawCircle(Offset(17, y), 1.5, Paint()..color = muted);
        canvas.drawLine(
          Offset(23, y),
          Offset(i == 0 ? 50 : 43, y),
          Paint()
            ..color = muted
            ..strokeWidth = 1.5
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.mode != mode ||
      oldDelegate.foreground != foreground ||
      oldDelegate.muted != muted ||
      oldDelegate.surface != surface;
}
