// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../presentation/widgets/app_glass_surface.dart';

import 'app_color_palette.dart';
import 'app_drawing_width_slider.dart';

class AppDrawingStyleControls extends StatelessWidget {
  const AppDrawingStyleControls({
    super.key,
    required this.canvasExtent,
    required this.selectedColor,
    required this.selectedStrokeWidth,
    required this.showColorSelection,
    required this.onColorChanged,
    required this.onPickColor,
    required this.onStrokeWidthChanged,
    required this.keyPrefix,
    this.brightness = Brightness.dark,
    this.previewClearance = 0,
    this.backgroundColor,
    this.showContrastShadow = false,
    this.embedded = false,
  });

  static const height = 120.0;

  final double canvasExtent;
  final Color selectedColor;
  final double selectedStrokeWidth;
  final bool showColorSelection;
  final ValueChanged<Color>? onColorChanged;
  final Future<Color?> Function()? onPickColor;
  final ValueChanged<double>? onStrokeWidthChanged;
  final String keyPrefix;
  final Brightness brightness;
  final double previewClearance;
  final Color? backgroundColor;
  final bool showContrastShadow;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final content = ColoredBox(
      key: ValueKey('$keyPrefix-style-controls-surface'),
      color: Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            key: ValueKey('$keyPrefix-width-control'),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AppDrawingWidthSlider(
              previewClearance: previewClearance,
              brightness: brightness,
              canvasExtent: canvasExtent,
              value: selectedStrokeWidth,
              onChanged: onStrokeWidthChanged,
              showContrastShadow: showContrastShadow,
            ),
          ),
          SizedBox(
            key: ValueKey('$keyPrefix-color-palette'),
            width: double.infinity,
            height: 72,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: AppColorPalette(
                brightness: brightness,
                keyPrefix: keyPrefix,
                selectedColor: selectedColor,
                showSelection: showColorSelection,
                onColorChanged: onColorChanged,
                onPickColor: onPickColor,
                showContrastShadow: showContrastShadow,
              ),
            ),
          ),
        ],
      ),
    );
    return embedded
        ? content
        : AppGlassSurface(
            clipChild: false,
            brightness: brightness,
            cornerRadius: 28,
            child: content,
          );
  }
}
