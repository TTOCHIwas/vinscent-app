import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';

enum WaitingFeature {
  character('조금 삐뚤어도, 우리답게'),
  voice('목소리를 녹음하고, 언제든 다시 듣고'),
  cards('각자의 하루를, 각자의 방식으로'),
  calendar('날짜마다 쌓이는 우리의 기록');

  const WaitingFeature(this.caption);
  final String caption;
}

class WaitingFeatureArtwork extends StatelessWidget {
  const WaitingFeatureArtwork({
    required this.feature,
    required this.progress,
    required this.reducedMotion,
    super.key,
  });

  final WaitingFeature feature;
  final Animation<double> progress;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _WaitingFeaturePainter(
          feature: feature,
          progress: progress,
          reducedMotion: reducedMotion,
        ),
      ),
    ),
  );
}

class _WaitingFeaturePainter extends CustomPainter {
  _WaitingFeaturePainter({
    required this.feature,
    required this.progress,
    required this.reducedMotion,
  }) : super(repaint: progress);

  final WaitingFeature feature;
  final Animation<double> progress;
  final bool reducedMotion;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 560, size.height / 720);
    final scene = _HandDrawnScene(canvas);
    final time = reducedMotion ? 3900.0 : progress.value * 4500;
    switch (feature) {
      case WaitingFeature.character:
        scene.drawCharacter(time);
      case WaitingFeature.voice:
        scene.drawVoice(time);
      case WaitingFeature.cards:
        scene.drawCards(time);
      case WaitingFeature.calendar:
        scene.drawCalendar(time);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WaitingFeaturePainter oldDelegate) =>
      feature != oldDelegate.feature ||
      progress != oldDelegate.progress ||
      reducedMotion != oldDelegate.reducedMotion;
}

class _HandDrawnScene {
  _HandDrawnScene(this.canvas);

  final Canvas canvas;
  double _alpha = 1;
  static const _black = Color(0xFF111111);
  static final _bunny = _bunnyPoints();
  static final _petals = List<Offset>.generate(81, (i) {
    final angle = i / 80 * math.pi * 2;
    final radius = 22 + 10 * math.cos(angle * 5);
    return Offset(math.cos(angle) * radius, math.sin(angle) * radius);
  });
  static final _days = List<TextPainter>.generate(
    30,
    (i) => TextPainter(
      text: TextSpan(
        text: '${i + 1}',
        style: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 24,
          color: _black,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(),
  );

  static double _ease(double value) {
    final t = value.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  Paint _paint({Color color = _black, double width = 3, bool fill = false}) =>
      Paint()
        ..color = color.withValues(alpha: _alpha)
        ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  void _opacity(double amount, VoidCallback draw) {
    if (amount <= 0) return;
    final previous = _alpha;
    _alpha *= amount;
    draw();
    _alpha = previous;
  }

  void _at(
    double x,
    double y,
    double scale,
    VoidCallback draw, {
    double rotation = 0,
  }) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rotation);
    canvas.scale(scale);
    draw();
    canvas.restore();
  }

  void _line(
    List<Offset> points, {
    double progress = 1,
    Color color = _black,
    double width = 3,
  }) {
    if (points.isEmpty || progress <= 0) return;
    final count = (points.length - 1) * progress;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      if (i <= count) {
        path.lineTo(points[i].dx, points[i].dy);
      } else {
        final part = count - i + 1;
        if (part > 0) {
          final point = Offset.lerp(points[i - 1], points[i], part)!;
          path.lineTo(point.dx, point.dy);
        }
        break;
      }
    }
    canvas.drawPath(path, _paint(color: color, width: width));
  }

  void _character(
    double x,
    double y,
    double scale, {
    double progress = 1,
    bool talking = false,
  }) {
    _at(x, y, scale, () {
      _line(_bunny, progress: progress);
      if (progress <= .9) return;
      _opacity(_ease((progress - .9) / .1), () {
        canvas.drawCircle(const Offset(-18, 9), 3, _paint(fill: true));
        canvas.drawCircle(const Offset(18, 7), 3, _paint(fill: true));
        if (talking) {
          canvas.drawOval(
            Rect.fromCenter(center: const Offset(0, 26), width: 10, height: 14),
            _paint(),
          );
        } else {
          _line(const [Offset(-7, 24), Offset(0, 29), Offset(8, 23)]);
        }
      });
    });
  }

  void _flower(double x, double y, double scale, [double progress = 1]) {
    _at(x, y, scale, () {
      _line(_petals, progress: progress);
      if (progress <= .9) return;
      canvas.drawCircle(Offset.zero, 6, _paint());
      _line(const [Offset(0, 32), Offset(-2, 58), Offset(5, 72)]);
      _line(const [
        Offset(-2, 53),
        Offset(-20, 43),
        Offset(-13, 60),
        Offset(-1, 60),
      ]);
    });
  }

  void _sun(double x, double y, double scale) {
    _at(x, y, scale, () {
      canvas.drawCircle(Offset.zero, 20, _paint());
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        _line([
          Offset(math.cos(angle) * 29, math.sin(angle) * 29),
          Offset(math.cos(angle) * 39, math.sin(angle) * 39),
        ]);
      }
    });
  }

  void _cloud(double x, double y, double scale) {
    _at(x, y, scale, () {
      canvas.drawPath(
        Path()
          ..moveTo(-28, 14)
          ..cubicTo(-54, 9, -44, -16, -25, -12)
          ..cubicTo(-30, -45, 14, -51, 21, -21)
          ..cubicTo(48, -31, 58, 13, 30, 15)
          ..quadraticBezierTo(1, 21, -28, 14),
        _paint(),
      );
    });
  }

  void _card(
    double x,
    double y,
    double rotation,
    int kind,
    double amount, {
    double scale = 1,
    bool hanging = true,
  }) {
    _opacity(
      amount,
      () => _at(x, y, scale, () {
        final outline = Path()
          ..moveTo(-104, 0)
          ..lineTo(106, 2)
          ..lineTo(104, 262.5)
          ..lineTo(-106, 261.5)
          ..close();
        canvas.drawPath(outline, _paint(color: Colors.white, fill: true));
        canvas.drawPath(outline, _paint(width: 2.5));
        _line(
          const [
            Offset(-93, 13),
            Offset(93, 13),
            Offset(93, 210),
            Offset(-93, 210),
            Offset(-93, 13),
          ],
          color: const Color(0xFFECECEC),
          width: 1.5,
        );
        if (kind == 0) {
          _flower(0, 93, 1.25);
        } else {
          _sun(-27, 70, .85);
          _cloud(25, 143, .9);
        }
        _line(
          const [
            Offset(-48, 237),
            Offset(-34, 234),
            Offset(-20, 238),
            Offset(-6, 235),
            Offset(8, 238),
            Offset(22, 234),
            Offset(36, 237),
            Offset(48, 235),
          ],
          color: const Color(0xFF777777),
          width: 2,
        );
        if (hanging) {
          final peg = RRect.fromRectAndRadius(
            const Rect.fromLTWH(-7, -29, 14, 42),
            const Radius.circular(3),
          );
          canvas.drawRRect(
            peg,
            _paint(color: const Color(0xFFD2B57F), fill: true),
          );
          canvas.drawRRect(
            peg,
            _paint(color: const Color(0xFFA58758), width: 1.5),
          );
        }
      }, rotation: rotation),
    );
  }

  void _clothesline([double opacity = 1]) {
    _opacity(
      opacity,
      () => canvas.drawPath(
        Path()
          ..moveTo(18, 79)
          ..quadraticBezierTo(280, 118, 542, 79),
        _paint(color: const Color(0xFFB18D60), width: 2),
      ),
    );
  }

  void drawCharacter(double time) {
    final move = _ease((time - 2500) / 1100);
    _clothesline(move);
    _character(
      280,
      352 + (579 - 352) * move,
      2,
      progress: _ease((time - 200) / 1800),
    );
  }

  void drawVoice(double time) {
    _clothesline();
    final playback = time >= 2250;
    final local = playback ? time - 2250 : time;
    final phase = (local % 1200) / 1200;
    final visible = _ease((local - 150) / 250);
    final finish = playback ? 1.0 : 1 - _ease((time - 1950) / 250);
    for (var i = 0; i < 3; i++) {
      final emphasisAt = playback ? .2 + i * .3 : .8 - i * .3;
      final emphasis = math.exp(-math.pow((phase - emphasisAt) / .16, 2));
      final x = (playback ? 432 + i * 19 : 128 - i * 19).toDouble();
      final direction = playback ? 1 : -1;
      _opacity(
        visible * finish * (.18 + .82 * emphasis),
        () => canvas.drawPath(
          Path()
            ..moveTo(x, 549 - i * 9)
            ..quadraticBezierTo(
              x + direction * (12 + i * 4),
              571,
              x,
              593 + i * 9,
            ),
          _paint(),
        ),
      );
    }
    _character(
      280,
      579,
      2,
      talking: playback && math.sin((time - 2250) / 180) > .1,
    );
  }

  void drawCards(double time) {
    _clothesline();
    _card(151, 108, -.055, 0, _ease((time - 150) / 320));
    _card(409, 108, .055, 1, _ease((time - 950) / 320));
    _character(280, 579, 2);
  }

  void drawCalendar(double time) {
    final transition = _ease(time / 650);
    _opacity(1 - transition, () => drawCards(4500));
    _opacity(transition, () {
      canvas.saveLayer(
        const Rect.fromLTWH(0, 90, 560, 500),
        Paint()..color = Colors.white.withValues(alpha: _alpha),
      );
      for (var i = 0; i < _days.length; i++) {
        final day = _days[i];
        final x = 43 + (i % 7) * 79 - day.width / 2;
        final y =
            127 +
            (i ~/ 7) * 107 -
            day.computeDistanceToActualBaseline(TextBaseline.alphabetic);
        day.paint(canvas, Offset(x, y));
      }
      canvas.restore();
      _flower(122, 270, .63, _ease((time - 650) / 700));
      _opacity(_ease((time - 1300) / 700), () => _sun(359, 170, .64));
      _opacity(_ease((time - 2050) / 700), () => _cloud(280, 379, .7));
      _character(201, 488, .43, progress: _ease((time - 2750) / 700));
      final cardsVisible = _ease((time - 700) / 450);
      _card(424, 363, -.12, 0, cardsVisible, scale: .24, hanging: false);
      _card(452, 363, .14, 1, cardsVisible, scale: .24, hanging: false);
    });
  }

  static List<Offset> _bunnyPoints() {
    final points = <Offset>[const Offset(-34, -18)];
    void curve(Offset a, Offset b, Offset c) {
      final start = points.last;
      for (var i = 1; i <= 18; i++) {
        final t = i / 18;
        final u = 1 - t;
        points.add(
          start * (u * u * u) +
              a * (3 * u * u * t) +
              b * (3 * u * t * t) +
              c * (t * t * t),
        );
      }
    }

    curve(
      const Offset(-63, -67),
      const Offset(-20, -94),
      const Offset(-10, -34),
    );
    curve(const Offset(2, -54), const Offset(27, -84), const Offset(34, -64));
    curve(const Offset(40, -50), const Offset(27, -29), const Offset(29, -22));
    curve(const Offset(83, 13), const Offset(54, 65), const Offset(-1, 64));
    curve(const Offset(-61, 66), const Offset(-79, 11), const Offset(-34, -18));
    return points;
  }
}
