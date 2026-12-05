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
            ink: colors.onSurfaceVariant,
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
    required this.ink,
    required this.surface,
    required this.photo,
  });
  final CalendarCellPreviewMode mode;
  final Color ink;
  final Color surface;
  final Color photo;

  static const _strokeWidth = 1.4;

  Paint get _outline => Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = _strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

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
    canvas.drawRRect(frame, _outline);
    final image = Rect.fromLTRB(
      bounds.left + 3,
      bounds.top + 3,
      bounds.right - 3,
      bounds.bottom - 8,
    );
    canvas.drawRect(image, Paint()..color = photo);
    canvas.drawCircle(Offset(image.right - 5, image.top + 5), 2, _outline);
    canvas.drawPath(
      Path()
        ..moveTo(image.left + 2, image.bottom - 3)
        ..quadraticBezierTo(
          image.left + image.width * 0.27,
          image.top + image.height * 0.47,
          image.left + image.width * 0.38,
          image.top + image.height * 0.55,
        )
        ..quadraticBezierTo(
          image.left + image.width * 0.51,
          image.bottom - 6,
          image.left + image.width * 0.62,
          image.bottom - 5,
        )
        ..quadraticBezierTo(
          image.left + image.width * 0.73,
          image.bottom - 6,
          image.right - 2,
          image.top + image.height * 0.62,
        ),
      _outline,
    );
  }

  void _drawArtwork(Canvas canvas, Rect bounds) {
    canvas.save();
    final scale = bounds.width / 48;
    canvas.translate(
      bounds.left,
      bounds.top + (bounds.height - 58 * scale) / 2,
    );
    canvas.scale(scale);
    final outline = _outline..strokeWidth = _strokeWidth / scale;
    canvas.drawPath(
      Path()
        ..moveTo(24, 12)
        ..cubicTo(16, 0, 8, 12, 15, 18)
        ..cubicTo(2, 21, 9, 34, 20, 27)
        ..cubicTo(21, 39, 34, 36, 31, 25)
        ..cubicTo(44, 30, 46, 16, 34, 15)
        ..cubicTo(39, 3, 25, 0, 24, 12)
        ..close(),
      outline,
    );
    canvas.drawOval(const Rect.fromLTWH(21, 16, 7, 7), outline);
    canvas.drawPath(
      Path()
        ..moveTo(25, 33)
        ..quadraticBezierTo(22, 44, 25, 53)
        ..moveTo(24, 46)
        ..quadraticBezierTo(12, 46, 12, 38)
        ..quadraticBezierTo(23, 37, 24, 46)
        ..quadraticBezierTo(35, 45, 36, 37)
        ..quadraticBezierTo(26, 37, 24, 46),
      outline,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PreviewPainter oldDelegate) =>
      oldDelegate.mode != mode ||
      oldDelegate.ink != ink ||
      oldDelegate.surface != surface ||
      oldDelegate.photo != photo;
}
