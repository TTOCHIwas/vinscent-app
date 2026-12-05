import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_launch_logo_artwork.dart';

class AppLaunchTimeline extends InheritedWidget {
  const AppLaunchTimeline({
    required this.clock,
    required super.child,
    super.key,
  });

  final Stopwatch clock;

  static Stopwatch? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLaunchTimeline>()?.clock;

  @override
  bool updateShouldNotify(AppLaunchTimeline oldWidget) =>
      clock != oldWidget.clock;
}

class AppLaunchLogo extends StatefulWidget {
  const AppLaunchLogo({super.key});

  @override
  State<AppLaunchLogo> createState() => _AppLaunchLogoState();
}

class _AppLaunchLogoState extends State<AppLaunchLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _repaint;
  final _localClock = Stopwatch()..start();

  @override
  void initState() {
    super.initState();
    _repaint = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _repaint.stop();
    } else if (!_repaint.isAnimating) {
      _repaint.repeat();
    }
  }

  @override
  void dispose() {
    _repaint.dispose();
    _localClock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clock = AppLaunchTimeline.of(context) ?? _localClock;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: '앱을 준비하는 중',
      image: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: 96,
          child: CustomPaint(
            painter: _LaunchLogoPainter(
              clock: clock,
              reducedMotion: reducedMotion,
              repaint: _repaint,
            ),
          ),
        ),
      ),
    );
  }
}

class _LaunchLogoPainter extends CustomPainter {
  _LaunchLogoPainter({
    required this.clock,
    required this.reducedMotion,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Stopwatch clock;
  final bool reducedMotion;
  static final _shapes = launchLogoArtwork
      .map((artwork) => _LogoShape(artwork.$1, artwork.$2, artwork.$3))
      .toList();

  static double _progress(double time, double start, double duration) {
    final t = ((time - start) / duration).clamp(0.0, 1.0);
    return t * t * t * (10 + t * (-15 + 6 * t));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = reducedMotion ? 2180.0 : clock.elapsedMicroseconds / 1000;
    final bounce = ((time - 1620) / 560).clamp(0.0, 1.0);
    final envelope = math.pow(math.sin(math.pi * bounce), 2).toDouble();
    final squash = .024 * math.sin(2 * math.pi * bounce) * envelope;
    final idleTime = math.max(time - 2120, 0.0);
    final breath = reducedMotion
        ? 1.0
        : 1 +
              .015 *
                  _progress(idleTime, 0, 700) *
                  math.sin(2 * math.pi * idleTime / 2800);
    canvas.save();
    canvas.translate(
      size.width / 2,
      size.height / 2 - 3.5 * envelope * envelope,
    );
    canvas.scale((1 + squash) * breath, breath / (1 + squash));
    final scale = math.min(size.width / 535, size.height / 471);
    canvas.scale(scale);
    canvas.translate(-535 / 2, -471 / 2);

    for (final side in [0, 1]) {
      final shapes = _shapes.where((shape) => shape.side == side).toList();
      final body = shapes.first.path(time, deformArms: true);
      final contour = body.computeMetrics().first;
      final traceProgress = _progress(time, 0, 600);
      if (traceProgress > 0) {
        canvas.drawPath(
          contour.extractPath(0, contour.length * _progress(time, 0, 600)),
          Paint()
            ..color = shapes.first.color.withValues(
              alpha: 1 - _progress(time, 750, 170),
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }

      const bounds = Rect.fromLTWH(-120, -120, 800, 720);
      canvas.saveLayer(bounds, Paint());
      for (final shape in shapes) {
        canvas.drawPath(
          shape == shapes.first ? body : shape.path(time),
          Paint()..color = shape.color,
        );
      }
      if (time < 960) {
        canvas.saveLayer(bounds, Paint()..blendMode = BlendMode.dstIn);
        canvas.drawPath(
          contour.extractPath(0, contour.length * _progress(time, 60, 580)),
          Paint()
            ..color = Colors.white.withValues(
              alpha: _progress(time, 60, 160) * _progress(time, 60, 200),
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8 + 352 * _progress(time, 280, 620)
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        );
        canvas.restore();
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LaunchLogoPainter oldDelegate) =>
      clock != oldDelegate.clock || reducedMotion != oldDelegate.reducedMotion;
}

class _LogoShape {
  _LogoShape(this.side, this.color, String svgPath)
    : segments = RegExp(r'([MLCHZ])([^MLCHZ]*)')
          .allMatches(svgPath)
          .map((match) {
            final numbers = RegExp(r'-?\d*\.?\d+')
                .allMatches(match[2]!)
                .map((value) => double.parse(value[0]!))
                .toList();
            return (match[1]!, numbers);
          })
          .toList();

  final int side;
  final Color color;
  final List<(String, List<double>)> segments;

  Path path(double time, {bool deformArms = false}) {
    final path = Path();
    var currentY = 0.0;
    for (final (command, numbers) in segments) {
      if (command == 'H') {
        path.lineTo(numbers[0], currentY);
        continue;
      }
      final points = <Offset>[];
      for (var i = 0; i < numbers.length; i += 2) {
        var x = numbers[i];
        var y = numbers[i + 1];
        if (deformArms && x > 200 && x < 357 && y >= 200 && y <= 410) {
          final progress = _LaunchLogoPainter._progress(
            time,
            y >= 266 && y <= 330 ? 820 : 920,
            700,
          );
          final remaining = progress - 1;
          final extension =
              1 + 2.05 * math.pow(remaining, 3) + 1.05 * math.pow(remaining, 2);
          final reach = math.min((x - 309).abs() / 85, 1);
          x = 309 + (x - 309) * extension;
          y -= 25 * math.sin(math.pi * progress) * reach;
        }
        points.add(Offset(x, y));
      }
      if (points.isNotEmpty) currentY = points.last.dy;
      switch (command) {
        case 'M':
          path.moveTo(points[0].dx, points[0].dy);
        case 'L':
          path.lineTo(points[0].dx, points[0].dy);
        case 'C':
          path.cubicTo(
            points[0].dx,
            points[0].dy,
            points[1].dx,
            points[1].dy,
            points[2].dx,
            points[2].dy,
          );
        case 'Z':
          path.close();
      }
    }
    return path;
  }
}
