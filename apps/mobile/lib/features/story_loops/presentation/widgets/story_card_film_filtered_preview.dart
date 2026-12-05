import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../application/story_card_film_shader.dart';
import '../../data/story_card_film_look.dart';

class StoryCardFilmFilteredPreview extends StatefulWidget {
  const StoryCardFilmFilteredPreview({
    super.key,
    required this.film,
    required this.child,
    this.image,
  });

  final StoryCardFilmState film;
  final Widget child;
  final ui.Image? image;

  @override
  State<StoryCardFilmFilteredPreview> createState() =>
      _StoryCardFilmFilteredPreviewState();
}

class _StoryCardFilmFilteredPreviewState
    extends State<StoryCardFilmFilteredPreview> {
  ui.FragmentShader? _shader;
  ui.ImageFilter? _imageFilter;
  ui.FragmentProgram? _program;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadFilter());
  }

  @override
  void didUpdateWidget(covariant StoryCardFilmFilteredPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.film != widget.film || oldWidget.image != widget.image) {
      unawaited(_loadFilter());
    }
  }

  Future<void> _loadFilter() async {
    final generation = ++_generation;
    final previousShader = _shader;
    _shader = null;
    _imageFilter = null;
    _program = null;
    previousShader?.dispose();

    if (widget.film.look == StoryCardFilmLook.original ||
        (widget.image == null && !ui.ImageFilter.isShaderFilterSupported)) {
      return;
    }

    try {
      final program = await StoryCardFilmShaderProgram.load();
      if (!mounted || generation != _generation) {
        return;
      }
      if (widget.image != null) {
        setState(() => _program = program);
        return;
      }
      final shader = StoryCardFilmShader.createForImageFilter(
        program: program,
        film: widget.film,
      );
      final imageFilter = ui.ImageFilter.shader(shader);
      setState(() {
        _shader = shader;
        _imageFilter = imageFilter;
      });
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Failed to prepare story card film preview: $error');
      }
    }
  }

  @override
  void dispose() {
    _generation += 1;
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    final program = _program;
    if (image != null && program != null) {
      return CustomPaint(
        painter: _FilmImagePainter(
          image: image,
          program: program,
          film: widget.film,
        ),
        child: const SizedBox.expand(),
      );
    }
    final imageFilter = _imageFilter;
    if (imageFilter == null) {
      return widget.child;
    }
    return ImageFiltered(
      key: const ValueKey('story-card-live-film-filter'),
      imageFilter: imageFilter,
      child: widget.child,
    );
  }
}

class _FilmImagePainter extends CustomPainter {
  const _FilmImagePainter({
    required this.image,
    required this.program,
    required this.film,
  });
  final ui.Image image;
  final ui.FragmentProgram program;
  final StoryCardFilmState film;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final shader = StoryCardFilmShader.create(
      program: program,
      outputSize: size,
      outputOrigin: Offset.zero,
      mapping: const StoryCardFilmImageMapping.identity(),
      backgroundColor: Colors.black,
      film: film,
      image: image,
    );
    try {
      canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    } finally {
      shader.dispose();
    }
  }

  @override
  bool shouldRepaint(_FilmImagePainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.program != program ||
      oldDelegate.film != film;
}
