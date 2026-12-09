import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/presentation/widgets/app_image_raster_scale.dart';
import '../../../recordings/presentation/widgets/home_character_recording_control.dart';
import '../../../recordings/presentation/widgets/home_recording_artwork_layer.dart';

class HomeSharedRecordingScene extends StatelessWidget {
  const HomeSharedRecordingScene({super.key});

  static const referenceExtent = 400.0;
  static const characterControlExtent = 250.0;
  static const characterBounds = Rect.fromLTWH(
    (referenceExtent - characterControlExtent) / 2,
    referenceExtent * .58 - characterControlExtent / 2,
    characterControlExtent,
    characterControlExtent,
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final displayExtent = math.min(
        constraints.maxWidth,
        constraints.maxHeight,
      );
      final scale = displayExtent.isFinite
          ? math.max(.001, displayExtent / referenceExtent)
          : 1.0;
      return AppImageRasterScale(
        scale: AppImageRasterScale.of(context) * scale,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox.square(
            key: const Key('home-shared-scene-canvas'),
            dimension: referenceExtent,
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: characterBounds,
                  child: const HomeCharacterRecordingControl(
                    size: characterControlExtent,
                  ),
                ),
                const Positioned.fill(child: HomeRecordingArtworkLayer()),
              ],
            ),
          ),
        ),
      );
    },
  );
}
