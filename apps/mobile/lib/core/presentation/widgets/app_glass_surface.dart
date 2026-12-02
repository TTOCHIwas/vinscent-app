import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AppGlassSurface extends StatefulWidget {
  const AppGlassSurface({
    super.key,
    required this.child,
    this.cornerRadius,
    this.brightness = Brightness.light,
    this.isPanel = false,
    this.clipChild = true,
  }) : assert(cornerRadius == null || cornerRadius >= 0);

  static const shaderAsset = 'shaders/app_glass.frag';
  static final _program = FragmentProgram.fromAsset(shaderAsset);

  final Widget child;
  final double? cornerRadius;
  final Brightness brightness;
  final bool isPanel;
  final bool clipChild;

  @override
  State<AppGlassSurface> createState() => _AppGlassSurfaceState();
}

class _AppGlassSurfaceState extends State<AppGlassSurface> {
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
      _configureShader(shader);
      _lensFilter = ImageFilter.shader(shader);
    }
  }

  @override
  void didUpdateWidget(AppGlassSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shader = _shader;
    if (shader != null &&
        (oldWidget.cornerRadius != widget.cornerRadius ||
            oldWidget.brightness != widget.brightness ||
            oldWidget.isPanel != widget.isPanel)) {
      _configureShader(shader);
      _lensFilter = ImageFilter.shader(shader);
    }
  }

  void _configureShader(FragmentShader shader) {
    shader
      ..setFloat(2, _pixelRatio)
      ..setFloat(3, 1)
      ..setFloat(4, widget.cornerRadius ?? -1)
      ..setFloat(5, widget.brightness == Brightness.dark ? 1 : 0)
      ..setFloat(6, widget.isPanel ? 1 : 0);
  }

  Future<void> _loadLens() async {
    if (!ImageFilter.isShaderFilterSupported) return;
    try {
      final program = await AppGlassSurface._program;
      if (!mounted) return;
      final shader = program.fragmentShader();
      try {
        _configureShader(shader);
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
        debugPrint('Glass refraction unavailable: $error');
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
    final dark = widget.brightness == Brightness.dark;
    final radius = BorderRadius.circular(widget.cornerRadius ?? 10000);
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
        foregroundPainter: _GlassRimPainter(
          highContrast: highContrast,
          dark: dark,
          cornerRadius: widget.cornerRadius,
        ),
        child: _GlassSurfaceContent(
          clipChild: widget.clipChild,
          backdrop: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: _lensFilter ?? _fallbackFilter,
              enabled: !highContrast,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: highContrast
                      ? dark
                            ? const Color(0xFF202024)
                            : AppColors.white
                      : null,
                  gradient: highContrast
                      ? null
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: dark
                              ? hasLens
                                    ? const [
                                        Color(0x242A302B),
                                        Color(0x08232A25),
                                        Color(0x18313B34),
                                      ]
                                    : const [
                                        Color(0xE0353C35),
                                        Color(0xD91E2421),
                                        Color(0xE02A302C),
                                      ]
                              : hasLens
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
                child: widget.clipChild
                    ? Material(color: Colors.transparent, child: widget.child)
                    : const SizedBox.expand(),
              ),
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _GlassSurfaceContent extends StatelessWidget {
  const _GlassSurfaceContent({
    required this.clipChild,
    required this.child,
    required this.backdrop,
  });

  final bool clipChild;
  final Widget child;
  final Widget backdrop;

  @override
  Widget build(BuildContext context) => clipChild
      ? backdrop
      : Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: backdrop),
            Material(color: Colors.transparent, child: child),
          ],
        );
}

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({
    required this.highContrast,
    required this.dark,
    this.cornerRadius,
  });

  final bool highContrast;
  final bool dark;
  final double? cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bounds = Offset.zero & size;
    final radius = Radius.circular(
      (cornerRadius ?? size.shortestSide / 2).clamp(0, size.shortestSide / 2),
    );
    final edge = RRect.fromRectAndRadius(bounds.deflate(0.5), radius);
    if (highContrast) {
      canvas.drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = dark ? const Color(0xFFCACDD0) : AppColors.textMuted,
      );
      return;
    }
    canvas.drawRRect(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [
                  Color(0xAAFFFFFF),
                  Color(0x28FFFFFF),
                  Color(0x10171B24),
                  Color(0x66FFFFFF),
                ]
              : const [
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
      highContrast != oldDelegate.highContrast ||
      dark != oldDelegate.dark ||
      cornerRadius != oldDelegate.cornerRadius;
}
