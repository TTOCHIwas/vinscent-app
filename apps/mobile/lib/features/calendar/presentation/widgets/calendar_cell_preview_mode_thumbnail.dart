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
            photo: colors.surfaceContainerHighest,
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
    required this.photo,
  });
  final CalendarCellPreviewMode mode;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color photo;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 68, size.height / 68);
    switch (mode) {
      case CalendarCellPreviewMode.all:
        _drawArtwork(canvas, const Rect.fromLTWH(5, 4, 39, 49));
        _drawCard(canvas, const Rect.fromLTWH(31, 26, 28, 35));
      case CalendarCellPreviewMode.cardsOnly:
        _drawCard(canvas, const Rect.fromLTWH(12, 12, 29, 37));
        _drawCard(canvas, const Rect.fromLTWH(25, 20, 29, 37));
      case CalendarCellPreviewMode.eventsOnly:
        _drawArtwork(canvas, const Rect.fromLTWH(10, 5, 48, 58));
    }
    canvas.restore();
  }

  void _drawCard(Canvas canvas, Rect bounds) {
    final frame = RRect.fromRectAndRadius(bounds, const Radius.circular(2));
    canvas.drawRRect(frame, Paint()..color = surface);
    canvas.drawRRect(
      frame,
      Paint()
        ..color = muted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final image = Rect.fromLTRB(
      bounds.left + 3,
      bounds.top + 3,
      bounds.right - 3,
      bounds.bottom - 8,
    );
    canvas.drawRect(image, Paint()..color = photo);
    canvas.drawCircle(
      Offset(image.right - 5, image.top + 5),
      2,
      Paint()..color = muted,
    );
    canvas.drawPath(
      Path()
        ..moveTo(image.left + 2, image.bottom - 3)
        ..lineTo(
          image.left + image.width * 0.38,
          image.top + image.height * 0.5,
        )
        ..lineTo(image.left + image.width * 0.62, image.bottom - 5)
        ..lineTo(image.right - 2, image.top + image.height * 0.62),
      Paint()
        ..color = muted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawArtwork(Canvas canvas, Rect bounds) {
    canvas.save();
    canvas.translate(bounds.left, bounds.top);
    canvas.scale(bounds.width / 48, bounds.height / 58);
    final ink = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(24, 12)
        ..cubicTo(16, 0, 8, 12, 15, 18)
        ..cubicTo(2, 21, 9, 34, 20, 27)
        ..cubicTo(21, 39, 34, 36, 31, 25)
        ..cubicTo(44, 30, 46, 16, 34, 15)
        ..cubicTo(39, 3, 25, 0, 24, 12)
        ..close(),
      ink,
    );
    canvas.drawOval(const Rect.fromLTWH(21, 16, 7, 7), ink);
    canvas.drawPath(
      Path()
        ..moveTo(25, 33)
        ..quadraticBezierTo(22, 44, 25, 53)
        ..moveTo(24, 46)
        ..quadraticBezierTo(12, 46, 12, 38)
        ..quadraticBezierTo(23, 37, 24, 46)
        ..quadraticBezierTo(35, 45, 36, 37)
        ..quadraticBezierTo(26, 37, 24, 46),
      ink,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.mode != mode ||
      oldDelegate.foreground != foreground ||
      oldDelegate.muted != muted ||
      oldDelegate.surface != surface ||
      oldDelegate.photo != photo;
}
