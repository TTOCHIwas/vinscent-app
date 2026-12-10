// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_sized_network_image.dart';
import '../../../../core/presentation/navigation/app_shared_element.dart';
import '../../../../core/presentation/widgets/app_media_reveal.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/story_card_scene.dart';
import '../../data/story_card_type.dart';

class StoryCardPreviewSurface extends StatelessWidget {
  const StoryCardPreviewSurface({
    super.key,
    required this.previewUrl,
    required this.width,
    this.cardType = StoryCardType.polaroid,
    this.layoutVersion = storyCardLegacyLayoutVersion,
    this.surfaceKey,
    this.onTap,
    this.semanticsLabel,
    this.cornerRadius = defaultCornerRadius,
    this.showShadow = true,
    this.aspectRatioOverride,
    this.isLoading = false,
    this.loadingBuilder,
    this.placeholderBuilder,
    this.revealMotion = AppMediaRevealMotion.scale,
    this.surfaceBuilder,
    this.imageProvider,
    this.placeholderImageProvider,
    this.cacheLogicalSize,
    this.gaplessPlayback = false,
    this.animateReveal = true,
    this.onImageReady,
    this.transitionTag,
    this.transitionKey,
  });

  final String? previewUrl;
  final double width;
  final StoryCardType cardType;
  final int layoutVersion;
  final Key? surfaceKey;
  final VoidCallback? onTap;
  final String? semanticsLabel;
  final double cornerRadius;
  final bool showShadow;
  final double? aspectRatioOverride;
  final bool isLoading;
  final WidgetBuilder? loadingBuilder;
  final WidgetBuilder? placeholderBuilder;
  final AppMediaRevealMotion revealMotion;
  final Widget Function(BuildContext context, Widget surface)? surfaceBuilder;
  final ImageProvider? imageProvider;
  final ImageProvider? placeholderImageProvider;
  final Size? cacheLogicalSize;
  final bool gaplessPlayback;
  final bool animateReveal;
  final VoidCallback? onImageReady;
  final Object? transitionTag;
  final GlobalKey? transitionKey;

  static const defaultCornerRadius = 0.8;

  static const shadows = [
    BoxShadow(color: Color(0x12000000), blurRadius: 8, offset: Offset(0, 4)),
  ];

  static double widthInFourByFiveSlot(
    double slotWidth,
    StoryCardType cardType, {
    int layoutVersion = storyCardLegacyLayoutVersion,
  }) {
    return slotWidth *
        (cardType.canvasAspectRatioFor(layoutVersion) /
            storyCardCanvasAspectRatio);
  }

  @override
  Widget build(BuildContext context) {
    final aspectRatio =
        aspectRatioOverride ?? cardType.canvasAspectRatioFor(layoutVersion);
    final height = width / aspectRatio;
    final borderRadius = BorderRadius.circular(cornerRadius);

    return AppSharedElement(
      tag: transitionTag,
      heroKey: transitionKey,
      flightChild: transitionTag == null
          ? null
          : StoryCardPreviewSurface(
              previewUrl: previewUrl,
              imageProvider: imageProvider,
              placeholderImageProvider: placeholderImageProvider,
              cacheLogicalSize: cacheLogicalSize,
              width: width,
              cardType: cardType,
              layoutVersion: layoutVersion,
              cornerRadius: cornerRadius,
              showShadow: showShadow,
              aspectRatioOverride: aspectRatioOverride,
              gaplessPlayback: gaplessPlayback,
              animateReveal: false,
              isLoading: isLoading,
              loadingBuilder: loadingBuilder,
              placeholderBuilder: placeholderBuilder,
            ),
      child: Semantics(
        label: semanticsLabel,
        button: onTap != null,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: surfaceKey,
            onTap: onTap,
            borderRadius: borderRadius,
            child: SizedBox(
              width: width,
              child: AspectRatio(
                aspectRatio: aspectRatio,
                child: isLoading
                    ? AppMediaReveal(
                        ready: false,
                        loadingBuilder: loadingBuilder,
                        child: const SizedBox.shrink(),
                      )
                    : AppSizedNetworkImage(
                        url: previewUrl,
                        imageProvider: imageProvider,
                        placeholderImageProvider: placeholderImageProvider,
                        cacheLogicalSize: cacheLogicalSize,
                        gaplessPlayback: gaplessPlayback,
                        animateReveal: animateReveal,
                        onImageReady: onImageReady,
                        logicalSize: Size(width, height),
                        loadingBuilder: loadingBuilder,
                        revealMotion: revealMotion,
                        fallbackBuilder:
                            placeholderBuilder ??
                            (_) => const _StoryCardPreviewPlaceholder(),
                        surfaceBuilder: (context, image) {
                          final surface = DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: borderRadius,
                              border: Border.all(
                                color: AppColors.wireframeBorder,
                              ),
                              boxShadow: showShadow ? shadows : null,
                            ),
                            child: ClipRRect(
                              borderRadius: borderRadius,
                              child: image,
                            ),
                          );
                          return surfaceBuilder?.call(context, surface) ??
                              surface;
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryCardPreviewPlaceholder extends StatelessWidget {
  const _StoryCardPreviewPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFF8F8F8),
      child: Center(
        child: Icon(
          Icons.auto_awesome_mosaic_outlined,
          size: 28,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
