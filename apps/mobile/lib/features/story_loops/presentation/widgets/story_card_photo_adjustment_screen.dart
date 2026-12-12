import 'story_card_interactive_viewport.dart';
import '../../../../core/presentation/layout/app_landscape_layout.dart';

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/story_card_film_look.dart';
import '../../data/story_card_scene.dart';
import 'story_card_film_filtered_preview.dart';
import 'story_card_film_look_selector.dart';
import 'story_card_photo_snap.dart';
import 'story_card_rotation_snap.dart';

typedef StoryCardPhotoAdjustmentDone = void Function(
  StoryCardBackgroundTransform transform,
  StoryCardFilmState film,
);

class StoryCardPhotoAdjustmentScreen extends StatefulWidget {
  const StoryCardPhotoAdjustmentScreen({
    super.key,
    required this.imageBytes,
    required this.cropAspectRatio,
    required this.initialTransform,
    required this.initialFilm,
    required this.onBack,
    required this.onDone,
    required this.onRemove,
  });

  final Uint8List imageBytes;
  final double cropAspectRatio;
  final StoryCardBackgroundTransform initialTransform;
  final StoryCardFilmState initialFilm;
  final VoidCallback onBack;
  final StoryCardPhotoAdjustmentDone onDone;
  final VoidCallback onRemove;

  @override
  State<StoryCardPhotoAdjustmentScreen> createState() =>
      _StoryCardPhotoAdjustmentScreenState();
}

class _StoryCardPhotoAdjustmentScreenState
    extends State<StoryCardPhotoAdjustmentScreen>
    with SingleTickerProviderStateMixin {
  static const _resetDuration = Duration(milliseconds: 180);
  static const _rotationGestureThreshold = 0.002;

  ui.Image? _image;
  Object? _decodeError;
  late StoryCardBackgroundTransform _transform;
  late StoryCardFilmState _film;
  late final AnimationController _resetController;
  final _rotationSnapController = StoryCardRotationSnapController();
  final _photoSnapController = StoryCardPhotoSnapController();
  StoryCardBackgroundTransform? _gestureStart;
  StoryCardBackgroundTransform? _resetStart;
  Offset _focalPointStart = Offset.zero;
  bool _rotationGestureDetected = false;
  bool _scaleGestureDetected = false;
  bool _horizontalPanDetected = false;
  bool _verticalPanDetected = false;
  bool _showAlignmentGuide = false;
  bool _showHorizontalCenterGuide = false;
  bool _showVerticalCenterGuide = false;
  bool _showWidthGuide = false;
  bool _showHeightGuide = false;

  @override
  void initState() {
    super.initState();
    _transform = widget.initialTransform;
    _film = widget.initialFilm.seed > 0
        ? widget.initialFilm
        : widget.initialFilm.copyWith(seed: StoryCardFilmSeed.now());
    _resetController = AnimationController(
      vsync: this,
      duration: _resetDuration,
    )..addListener(_animateReset);
    unawaited(_decodeImage());
  }

  @override
  void dispose() {
    _resetController.dispose();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _decodeImage() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _image = frame.image);
    } catch (error) {
      if (mounted) {
        setState(() => _decodeError = error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final frame = _cropFrame(context, constraints.biggest);
          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                key: const ValueKey('story-card-photo-adjustment-gesture'),
                behavior: HitTestBehavior.opaque,
                onScaleStart: _handleScaleStart,
                onScaleUpdate: (details) =>
                    _handleScaleUpdate(details, frame.size),
                onScaleEnd: _handleScaleEnd,
                child: _AdjustmentPhoto(
                  image: _image,
                  decodeError: _decodeError,
                  frame: frame,
                  transform: _transform,
                  film: _film,
                ),
              ),
              IgnorePointer(
                child: CustomPaint(painter: _CropMaskPainter(frame: frame)),
              ),
              IgnorePointer(
                child: AnimatedOpacity(
                  key: const ValueKey(
                    'story-card-photo-adjustment-alignment-guide',
                  ),
                  opacity: _showAlignmentGuide ? 1 : 0,
                  duration: const Duration(milliseconds: 140),
                  child: CustomPaint(
                    painter: _PhotoAlignmentGuidePainter(
                      frame: frame,
                      showHorizontalCenter: _showHorizontalCenterGuide,
                      showVerticalCenter: _showVerticalCenterGuide,
                      showWidthEdges: _showWidthGuide,
                      showHeightEdges: _showHeightGuide,
                    ),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: frame,
                child: IgnorePointer(
                  child: SizedBox(
                    key: const ValueKey(
                      'story-card-photo-adjustment-crop-frame',
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    key: const ValueKey('story-card-photo-adjustment-back'),
                    tooltip: '뒤로',
                    onPressed: widget.onBack,
                    color: Colors.white,
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    key: const ValueKey('story-card-photo-adjustment-done'),
                    tooltip: '사진 적용',
                    onPressed: _completeAdjustment,
                    color: Colors.white,
                    icon: const Icon(Icons.check_rounded, size: 28),
                  ),
                ),
              ),
              Positioned(
                right: 14,
                bottom: MediaQuery.paddingOf(context).bottom + 82,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const ValueKey('story-card-photo-adjustment-reset'),
                      tooltip: '사진 조정 초기화',
                      onPressed: _isTransformInitial ? null : _resetTransform,
                      color: Colors.white,
                      disabledColor: Colors.white38,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0x8A000000),
                        disabledBackgroundColor: const Color(0x52000000),
                      ),
                      icon: const Icon(LucideIcons.rotateCcw, size: 23),
                    ),
                    const SizedBox(height: 8),
                    IconButton(
                      key: const ValueKey('story-card-photo-adjustment-remove'),
                      tooltip: '사진 제거',
                      onPressed: widget.onRemove,
                      color: Colors.white,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0x8A000000),
                      ),
                      icon: const Icon(LucideIcons.trash2, size: 23),
                    ),
                  ],
                ),
              ),
              Positioned(
                key: const ValueKey('story-card-photo-adjustment-filter'),
                left: AppLandscapeLayout.of(context).isLandscape ? null : 12,
                width: AppLandscapeLayout.of(context).isLandscape ? 288 : null,
                right: 12,
                bottom: MediaQuery.paddingOf(context).bottom + 14,
                child: StoryCardFilmLookSelector(
                  overPhoto: true,
                  selectedLook: _film.look,
                  onLookChanged: _selectFilm,
                  keyPrefix: 'story-card-photo-adjustment-film',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Rect _cropFrame(BuildContext context, Size size) {
    final padding = MediaQuery.paddingOf(context);
    final landscape = AppLandscapeLayout.of(context).isLandscape;
    final available = landscape
        ? storyCardViewportInsets(context).deflateRect(Offset.zero & size)
        : Rect.fromLTRB(
            16,
            padding.top + 68,
            size.width - (landscape ? 324 : 16),
            size.height - padding.bottom - (landscape ? 16 : 94),
          );
    if (available.isEmpty) {
      return Rect.zero;
    }
    final widthFromHeight = available.height * widget.cropAspectRatio;
    final width = math.min(available.width, widthFromHeight);
    final height = width / widget.cropAspectRatio;
    return Rect.fromCenter(
      center: available.center,
      width: width,
      height: height,
    );
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _resetController.stop();
    _resetStart = null;
    _gestureStart = _transform;
    _focalPointStart = details.localFocalPoint;
    _rotationSnapController.begin(_transform.rotation);
    _photoSnapController.end();
    _rotationGestureDetected = false;
    _scaleGestureDetected = false;
    _horizontalPanDetected = false;
    _verticalPanDetected = false;
    if (_showAlignmentGuide) {
      setState(_clearAlignmentGuides);
    }
  }

  void _handleScaleUpdate(ScaleUpdateDetails details, Size frameSize) {
    final start = _gestureStart;
    final image = _image;
    if (start == null || frameSize.isEmpty) {
      return;
    }
    final delta = details.localFocalPoint - _focalPointStart;
    _rotationGestureDetected =
        _rotationGestureDetected ||
        (details.pointerCount > 1 &&
            details.rotation.abs() > _rotationGestureThreshold);
    final rotation = _rotationSnapController.resolve(
      start.rotation + details.rotation,
    );
    _scaleGestureDetected =
        _scaleGestureDetected ||
        (details.pointerCount > 1 && (details.scale - 1).abs() > 0.002);
    _horizontalPanDetected = _horizontalPanDetected || delta.dx.abs() > 0.5;
    _verticalPanDetected = _verticalPanDetected || delta.dy.abs() > 0.5;
    final snap = _photoSnapController.resolve(
      imageSize: image == null
          ? Size.zero
          : Size(image.width.toDouble(), image.height.toDouble()),
      frameSize: frameSize,
      snapScale: _scaleGestureDetected,
      transform: StoryCardBackgroundTransform(
        scale: (start.scale * details.scale)
            .clamp(storyCardMinBackgroundScale, storyCardMaxBackgroundScale)
            .toDouble(),
        offsetX: (start.offsetX + delta.dx / frameSize.width)
            .clamp(-2.0, 2.0)
            .toDouble(),
        offsetY: (start.offsetY + delta.dy / frameSize.height)
            .clamp(-2.0, 2.0)
            .toDouble(),
        rotation: rotation.angle,
      ),
    );
    final rotationGuide = _rotationGestureDetected && rotation.isSnapped;
    final horizontalGuide =
        rotationGuide || (_verticalPanDetected && snap.isCenterYSnapped);
    final verticalGuide =
        rotationGuide || (_horizontalPanDetected && snap.isCenterXSnapped);
    final widthGuide = snap.isWidthSnapped;
    final heightGuide = snap.isHeightSnapped;
    final showAlignmentGuide =
        horizontalGuide || verticalGuide || widthGuide || heightGuide;
    if ((horizontalGuide && !_showHorizontalCenterGuide) ||
        (verticalGuide && !_showVerticalCenterGuide) ||
        (widthGuide && !_showWidthGuide) ||
        (heightGuide && !_showHeightGuide) ||
        (rotationGuide && rotation.didSnap)) {
      unawaited(HapticFeedback.selectionClick());
    }
    setState(() {
      _transform = snap.transform;
      _showAlignmentGuide = showAlignmentGuide;
      _showHorizontalCenterGuide = horizontalGuide;
      _showVerticalCenterGuide = verticalGuide;
      _showWidthGuide = widthGuide;
      _showHeightGuide = heightGuide;
    });
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _gestureStart = null;
    _rotationSnapController.end();
    _photoSnapController.end();
    _rotationGestureDetected = false;
    if (_showAlignmentGuide) {
      setState(_clearAlignmentGuides);
    }
  }

  void _clearAlignmentGuides() {
    _showAlignmentGuide = false;
    _showHorizontalCenterGuide = false;
    _showVerticalCenterGuide = false;
    _showWidthGuide = false;
    _showHeightGuide = false;
  }

  bool get _isTransformInitial {
    const initial = StoryCardBackgroundTransform.initial();
    return (_transform.scale - initial.scale).abs() < 0.0001 &&
        (_transform.offsetX - initial.offsetX).abs() < 0.0001 &&
        (_transform.offsetY - initial.offsetY).abs() < 0.0001 &&
        (_transform.rotation - initial.rotation).abs() < 0.0001;
  }

  void _resetTransform() {
    _gestureStart = null;
    _rotationSnapController.end();
    _photoSnapController.end();
    _rotationGestureDetected = false;
    _resetStart = _transform;
    setState(_clearAlignmentGuides);
    unawaited(HapticFeedback.selectionClick());
    _resetController.forward(from: 0);
  }

  void _animateReset() {
    final start = _resetStart;
    if (start == null) {
      return;
    }
    final progress = Curves.easeOutCubic.transform(_resetController.value);
    setState(() {
      _transform = _lerpTransform(
        start,
        const StoryCardBackgroundTransform.initial(),
        progress,
      );
    });
    if (_resetController.isCompleted) {
      _resetStart = null;
    }
  }

  void _completeAdjustment() {
    if (_resetController.isAnimating) {
      _resetController.stop();
      _resetStart = null;
      _transform = const StoryCardBackgroundTransform.initial();
    }
    widget.onDone(_transform, _film);
  }

  void _selectFilm(StoryCardFilmLook look) {
    setState(() {
      _film = _film.copyWith(look: look);
    });
  }
}

StoryCardBackgroundTransform _lerpTransform(
  StoryCardBackgroundTransform start,
  StoryCardBackgroundTransform end,
  double progress,
) {
  return StoryCardBackgroundTransform(
    scale: ui.lerpDouble(start.scale, end.scale, progress)!,
    offsetX: ui.lerpDouble(start.offsetX, end.offsetX, progress)!,
    offsetY: ui.lerpDouble(start.offsetY, end.offsetY, progress)!,
    rotation: ui.lerpDouble(start.rotation, end.rotation, progress)!,
  );
}

class _AdjustmentPhoto extends StatelessWidget {
  const _AdjustmentPhoto({
    required this.image,
    required this.decodeError,
    required this.frame,
    required this.transform,
    required this.film,
  });

  final ui.Image? image;
  final Object? decodeError;
  final Rect frame;
  final StoryCardBackgroundTransform transform;
  final StoryCardFilmState film;

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    if (decodeError != null) {
      return const Center(
        child: Text('사진을 불러오지 못했어요.', style: TextStyle(color: Colors.white)),
      );
    }
    if (image == null || frame.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
      );
    }

    final coverScale = math.max(
      frame.width / image.width,
      frame.height / image.height,
    );
    final imageSize = Size(image.width * coverScale, image.height * coverScale);
    final center = frame.center.translate(
      transform.offsetX * frame.width,
      transform.offsetY * frame.height,
    );

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          left: center.dx - imageSize.width / 2,
          top: center.dy - imageSize.height / 2,
          width: imageSize.width,
          height: imageSize.height,
          child: Transform.rotate(
            angle: transform.rotation,
            child: Transform.scale(
              scale: transform.scale,
              child: StoryCardFilmFilteredPreview(
                film: film,
                image: image,
                child: RawImage(
                  image: image,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CropMaskPainter extends CustomPainter {
  const _CropMaskPainter({required this.frame});

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final frameShape = RRect.fromRectAndRadius(frame, const Radius.circular(2));
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(frameShape);
    canvas.drawPath(mask, Paint()..color = const Color(0x73000000));
    canvas.drawRRect(
      frameShape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xE6FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _CropMaskPainter oldDelegate) {
    return oldDelegate.frame != frame;
  }
}

class _PhotoAlignmentGuidePainter extends CustomPainter {
  const _PhotoAlignmentGuidePainter({
    required this.frame,
    required this.showHorizontalCenter,
    required this.showVerticalCenter,
    required this.showWidthEdges,
    required this.showHeightEdges,
  });

  final Rect frame;
  final bool showHorizontalCenter;
  final bool showVerticalCenter;
  final bool showWidthEdges;
  final bool showHeightEdges;

  @override
  void paint(Canvas canvas, Size size) {
    if (frame.isEmpty) {
      return;
    }
    final horizontalStart = Offset(frame.left, frame.center.dy);
    final horizontalEnd = Offset(frame.right, frame.center.dy);
    final verticalStart = Offset(frame.center.dx, frame.top);
    final verticalEnd = Offset(frame.center.dx, frame.bottom);
    final shadowPaint = Paint()
      ..color = const Color(0x66000000)
      ..strokeWidth = 3;
    final guidePaint = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..strokeWidth = 1;

    final lines = <(Offset, Offset)>[
      if (showHorizontalCenter) (horizontalStart, horizontalEnd),
      if (showVerticalCenter) (verticalStart, verticalEnd),
      if (showWidthEdges) ...[
        (frame.topLeft, frame.bottomLeft),
        (frame.topRight, frame.bottomRight),
      ],
      if (showHeightEdges) ...[
        (frame.topLeft, frame.topRight),
        (frame.bottomLeft, frame.bottomRight),
      ],
    ];
    for (final paint in [shadowPaint, guidePaint]) {
      for (final (start, end) in lines) {
        canvas.drawLine(start, end, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PhotoAlignmentGuidePainter oldDelegate) {
    return oldDelegate.frame != frame ||
        oldDelegate.showHorizontalCenter != showHorizontalCenter ||
        oldDelegate.showVerticalCenter != showVerticalCenter ||
        oldDelegate.showWidthEdges != showWidthEdges ||
        oldDelegate.showHeightEdges != showHeightEdges;
  }
}
