import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class CalendarQuickEventGlass extends StatefulWidget {
  const CalendarQuickEventGlass({super.key, required this.child});

  static const shaderAsset = 'shaders/calendar_quick_event_glass.frag';
  static final _program = FragmentProgram.fromAsset(shaderAsset);

  final Widget child;

  @override
  State<CalendarQuickEventGlass> createState() =>
      _CalendarQuickEventGlassState();
}

class _CalendarQuickEventGlassState extends State<CalendarQuickEventGlass> {
  static final _fallbackFilter = ImageFilter.blur(sigmaX: 12, sigmaY: 12);
  FragmentShader? _shader;
  ImageFilter? _lensFilter;
  double _pixelRatio = 1;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLens());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final shader = _shader;
    if (shader != null) {
      shader.setFloat(2, _pixelRatio);
      _lensFilter = ImageFilter.shader(shader);
    }
  }

  Future<void> _loadLens() async {
    if (!ImageFilter.isShaderFilterSupported) return;
    try {
      final program = await CalendarQuickEventGlass._program;
      if (!mounted) return;
      final shader = program.fragmentShader();
      try {
        shader
          ..setFloat(2, _pixelRatio)
          ..setFloat(3, 1);
        final filter = ImageFilter.shader(shader);
        setState(() {
          _shader = shader;
          _lensFilter = filter;
        });
      } catch (_) {
        shader.dispose();
        rethrow;
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Calendar input refraction unavailable: $error');
      }
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final hasLens = _lensFilter != null;
    final radius = BorderRadius.circular(100);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x10171B24),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 1,
            offset: Offset(0, 0.5),
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _GlassRimPainter(highContrast: highContrast),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: _lensFilter ?? _fallbackFilter,
            enabled: !highContrast,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: highContrast ? AppColors.white : null,
                gradient: highContrast
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: hasLens
                            ? const [
                                Color(0x24FFFFFF),
                                Color(0x04FFFFFF),
                                Color(0x0FDEE6F0),
                              ]
                            : const [
                                Color(0xE0FFFFFF),
                                Color(0xD6FFFFFF),
                                Color(0xD9F0F3F6),
                              ],
                        stops: const [0, 0.55, 1],
                      ),
                borderRadius: radius,
              ),
              child: Material(color: Colors.transparent, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({required this.highContrast});

  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bounds = Offset.zero & size;
    final radius = Radius.circular(size.shortestSide / 2);
    final edge = RRect.fromRectAndRadius(bounds.deflate(0.5), radius);
    if (highContrast) {
      canvas.drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AppColors.textMuted,
      );
      return;
    }
    canvas.drawRRect(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFAFFFFFF),
            Color(0x55FFFFFF),
            Color(0x24667486),
            Color(0xCCFFFFFF),
          ],
          stops: [0, 0.4, 0.72, 1],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds.deflate(1.7), radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x9EFFFFFF), Color(0x00FFFFFF), Color(0x0D34445B)],
          stops: [0, 0.42, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_GlassRimPainter oldDelegate) =>
      highContrast != oldDelegate.highContrast;
}
