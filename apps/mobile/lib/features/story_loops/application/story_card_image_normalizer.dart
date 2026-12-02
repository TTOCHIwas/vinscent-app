import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as image;

import 'story_card_face_effect.dart';

class StoryCardImageNormalizer {
  const StoryCardImageNormalizer({
    this.characterCompositor = const StoryCardCharacterCompositor(),
  });

  static const _maximumDimension = 2048;
  static const _minimumResizeDimension = 960;
  static const _maximumEncodedBytes = 5 * 1024 * 1024;

  final StoryCardCharacterCompositor characterCompositor;

  Future<Uint8List> normalize(
    Uint8List source, {
    StoryCardCharacterComposition? characterComposition,
    bool mirrorHorizontally = false,
  }) => compute(_normalize, (
    source: source,
    characterComposition: characterComposition,
    mirrorHorizontally: mirrorHorizontally,
    characterCompositor: characterCompositor,
  ), debugLabel: 'story-card-image-normalization');

  static Uint8List _normalize(_NormalizationRequest request) {
    final (
      :source,
      :characterComposition,
      :mirrorHorizontally,
      :characterCompositor,
    ) = request;
    final image.Image? decoded;
    try {
      decoded = image.decodeImage(source);
    } catch (_) {
      throw const FormatException('Unsupported image format.');
    }
    if (decoded == null) {
      throw const FormatException('Unsupported image format.');
    }

    final needsOrientation =
        decoded.exif.imageIfd.hasOrientation &&
        decoded.exif.imageIfd.orientation != 1;
    if (source.length <= _maximumEncodedBytes &&
        source.length >= 2 &&
        source[0] == 0xFF &&
        source[1] == 0xD8 &&
        decoded.width <= _maximumDimension &&
        decoded.height <= _maximumDimension &&
        !needsOrientation &&
        !mirrorHorizontally &&
        characterComposition == null) {
      return source;
    }

    var normalized = needsOrientation
        ? image.bakeOrientation(decoded)
        : decoded;
    if (normalized.width > _maximumDimension ||
        normalized.height > _maximumDimension) {
      normalized = normalized.width >= normalized.height
          ? image.copyResize(
              normalized,
              width: _maximumDimension,
              interpolation: image.Interpolation.average,
            )
          : image.copyResize(
              normalized,
              height: _maximumDimension,
              interpolation: image.Interpolation.average,
            );
    }

    if (mirrorHorizontally) {
      normalized = image.flipHorizontal(normalized);
    }

    if (characterComposition != null) {
      final asset = characterComposition.asset;
      final placement = StoryCardCharacterPlacement.calculate(
        face: characterComposition.face,
        characterAspectRatio: asset.aspectRatio,
        viewportSize: Size(
          normalized.width.toDouble(),
          normalized.height.toDouble(),
        ),
      );
      normalized = characterCompositor.composite(
        background: normalized,
        characterBytes: asset.bytes,
        normalizedPlacement: placement,
      );
    }

    var encoded = image.encodeJpg(normalized, quality: 90);
    if (encoded.length > _maximumEncodedBytes) {
      encoded = image.encodeJpg(normalized, quality: 85);
    }
    while (encoded.length > _maximumEncodedBytes &&
        normalized.width > _minimumResizeDimension &&
        normalized.height > _minimumResizeDimension) {
      normalized = image.copyResize(
        normalized,
        width: (normalized.width * 0.8).round(),
        height: (normalized.height * 0.8).round(),
        interpolation: image.Interpolation.average,
      );
      encoded = image.encodeJpg(normalized, quality: 85);
    }

    if (encoded.length > _maximumEncodedBytes) {
      throw const FormatException('Image is too large.');
    }

    return encoded;
  }
}

typedef _NormalizationRequest = ({
  Uint8List source,
  StoryCardCharacterComposition? characterComposition,
  bool mirrorHorizontally,
  StoryCardCharacterCompositor characterCompositor,
});
