import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_media_reveal.dart';
import 'app_network_image.dart';
import 'app_media_loading_group.dart';
import 'app_image_raster_scale.dart';

typedef AppNetworkImageFallbackBuilder = Widget Function(BuildContext context);

class AppSizedNetworkImage extends StatefulWidget {
  const AppSizedNetworkImage({
    super.key,
    required this.url,
    required this.logicalSize,
    required this.fallbackBuilder,
    this.imageProvider,
    this.placeholderImageProvider,
    this.cacheLogicalSize,
    this.gaplessPlayback = false,
    this.fit = BoxFit.contain,
    this.surfaceBuilder,
    this.loadingBuilder,
    this.revealMotion = AppMediaRevealMotion.scale,
    this.animateReveal = true,
    this.onImageReady,
  });

  final String? url;
  final ImageProvider? imageProvider;
  final ImageProvider? placeholderImageProvider;
  final Size logicalSize;
  final AppNetworkImageFallbackBuilder fallbackBuilder;
  final Size? cacheLogicalSize;
  final bool gaplessPlayback;
  final BoxFit fit;
  final Widget Function(BuildContext context, Widget image)? surfaceBuilder;
  final WidgetBuilder? loadingBuilder;
  final AppMediaRevealMotion revealMotion;
  final bool animateReveal;
  final VoidCallback? onImageReady;

  @override
  State<AppSizedNetworkImage> createState() => _AppSizedNetworkImageState();
}

class _AppSizedNetworkImageState extends State<AppSizedNetworkImage> {
  var _hasFrame = false;
  var _notifiedReady = false;
  AppMediaLoadingTracker? _loadingGroup;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final group = AppMediaLoadingGroup.maybeOf(context);
    if (!identical(group, _loadingGroup)) {
      _loadingGroup?.update(this, loading: false);
      _loadingGroup = group;
    }
  }

  @override
  void dispose() {
    _loadingGroup?.update(this, loading: false);
    super.dispose();
  }

  @override
  void didUpdateWidget(AppSizedNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.imageProvider != widget.imageProvider) {
      _notifiedReady = false;
    }
    if (!widget.gaplessPlayback &&
        (oldWidget.url != widget.url ||
            oldWidget.imageProvider != widget.imageProvider)) {
      _hasFrame = false;
      _loadingGroup?.update(this, loading: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageProvider = widget.imageProvider ?? _networkImage(widget.url);
    final logicalSize = widget.logicalSize;
    final resolvedCacheLogicalSize = widget.cacheLogicalSize ?? logicalSize;
    if (imageProvider == null ||
        !_isUsableSize(logicalSize) ||
        !_isUsableSize(resolvedCacheLogicalSize)) {
      _hasFrame = false;
      _loadingGroup?.update(this, loading: false);
      final fallback = widget.fallbackBuilder(context);
      final surface =
          widget.surfaceBuilder?.call(context, fallback) ?? fallback;
      return _loadingGroup == null
          ? surface
          : _revealSurface(surface, ready: true, synchronous: true);
    }

    final pixelRatio =
        MediaQuery.devicePixelRatioOf(context) *
        AppImageRasterScale.of(context);
    final cacheWidth = math.max(
      1,
      (resolvedCacheLogicalSize.width * pixelRatio).round(),
    );
    final cacheHeight = math.max(
      1,
      (resolvedCacheLogicalSize.height * pixelRatio).round(),
    );

    return SizedBox.fromSize(
      size: logicalSize,
      child: Image(
        image: ResizeImage.resizeIfNeeded(
          cacheWidth,
          cacheHeight,
          imageProvider,
        ),
        width: logicalSize.width,
        height: logicalSize.height,
        fit: widget.fit,
        gaplessPlayback: widget.gaplessPlayback,
        frameBuilder: (context, child, frame, synchronous) {
          if (frame != null) {
            _hasFrame = true;
            if (!_notifiedReady) {
              _notifiedReady = true;
              widget.onImageReady?.call();
            }
          }
          final ready = frame != null || (widget.gaplessPlayback && _hasFrame);
          _loadingGroup?.update(this, loading: !ready);
          final surface = widget.surfaceBuilder?.call(context, child) ?? child;
          return _revealSurface(
            surface,
            ready: ready,
            synchronous: synchronous,
          );
        },
        errorBuilder: (context, error, stackTrace) {
          _loadingGroup?.update(this, loading: false);
          final fallback = widget.fallbackBuilder(context);
          final surface =
              widget.surfaceBuilder?.call(context, fallback) ?? fallback;
          return _loadingGroup == null
              ? surface
              : _revealSurface(surface, ready: true, synchronous: true);
        },
      ),
    );
  }

  Widget _revealSurface(
    Widget surface, {
    required bool ready,
    required bool synchronous,
  }) {
    final hasPlaceholder =
        widget.placeholderImageProvider != null &&
        widget.loadingBuilder == null;
    final loadingBuilder =
        widget.loadingBuilder ?? (hasPlaceholder ? _buildPlaceholder : null);
    final group = _loadingGroup;
    if (group == null) {
      return AppMediaReveal(
        ready: ready,
        synchronous: synchronous,
        motion: widget.revealMotion,
        animate: widget.animateReveal && !hasPlaceholder,
        loadingBuilder: loadingBuilder,
        child: surface,
      );
    }
    return AnimatedBuilder(
      animation: group,
      builder: (context, _) {
        final canReveal = ready && group.canReveal;
        if (canReveal && _hasFrame) group.imagePresented();
        return AppMediaReveal(
          ready: canReveal,
          synchronous: synchronous,
          motion: widget.revealMotion,
          animate: widget.animateReveal && !hasPlaceholder,
          loadingBuilder: loadingBuilder ?? (_) => const SizedBox.expand(),
          child: surface,
        );
      },
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    final size = widget.logicalSize;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final image = Image(
      image: ResizeImage.resizeIfNeeded(
        math.max(1, (size.width * ratio).round()),
        math.max(1, (size.height * ratio).round()),
        widget.placeholderImageProvider!,
      ),
      width: size.width,
      height: size.height,
      fit: widget.fit,
      errorBuilder: (context, error, stack) => widget.fallbackBuilder(context),
    );
    return widget.surfaceBuilder?.call(context, image) ?? image;
  }
}

ImageProvider? _networkImage(String? url) {
  if (url == null) return null;
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return null;
  }
  return AppNetworkImage(url);
}

bool _isUsableSize(Size size) {
  return size.width.isFinite && size.height.isFinite && !size.isEmpty;
}
