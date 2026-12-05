// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_glass_bottom_sheet.dart';
import 'app_glass_icon_button.dart';

Future<Color?> showAppHsvColorPickerSheet({
  required BuildContext context,
  required Color initialColor,
}) {
  return showAppGlassBottomSheet<Color>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    brightness: Brightness.dark,
    builder: (context) => AppHsvColorPickerSheet(initialColor: initialColor),
  );
}

class AppHsvColorPickerSheet extends StatefulWidget {
  const AppHsvColorPickerSheet({super.key, required this.initialColor});

  final Color initialColor;

  @override
  State<AppHsvColorPickerSheet> createState() => _AppHsvColorPickerSheetState();
}

class _AppHsvColorPickerSheetState extends State<AppHsvColorPickerSheet> {
  late HSVColor _selectedColor;

  @override
  void initState() {
    super.initState();
    _selectedColor = HSVColor.fromColor(widget.initialColor).withAlpha(1);
  }

  @override
  Widget build(BuildContext context) {
    final color = _selectedColor.toColor();
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        key: const ValueKey('app-hsv-color-picker-sheet'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Align(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0x40FFFFFF),
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                ),
                child: SizedBox(width: 36, height: 4),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AppGlassIconButton(
                  buttonKey: const ValueKey('app-hsv-color-picker-cancel'),
                  tooltip: '색상 선택 취소',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 24),
                ),
                Expanded(
                  child: Center(
                    child: Semantics(
                      label: '선택 색상 ${_hexLabel(color)}',
                      child: DecoratedBox(
                        key: const ValueKey('app-hsv-color-picker-preview'),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0x66FFFFFF)),
                        ),
                        child: const SizedBox.square(dimension: 32),
                      ),
                    ),
                  ),
                ),
                AppGlassIconButton(
                  buttonKey: const ValueKey('app-hsv-color-picker-apply'),
                  tooltip: '색상 적용',
                  onPressed: () => Navigator.of(context).pop(color),
                  icon: const Icon(Icons.check_rounded, size: 26),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: _SaturationValueField(
                  color: _selectedColor,
                  onChanged: (value) => setState(() => _selectedColor = value),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _HueSlider(
              color: _selectedColor,
              onChanged: (value) => setState(() => _selectedColor = value),
            ),
          ],
        ),
      ),
    );
  }

  String _hexLabel(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}

class _SaturationValueField extends StatelessWidget {
  const _SaturationValueField({required this.color, required this.onChanged});

  final HSVColor color;
  final ValueChanged<HSVColor> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        void update(Offset position) {
          final saturation = (position.dx / size.width).clamp(0.0, 1.0);
          final value = 1 - (position.dy / size.height).clamp(0.0, 1.0);
          onChanged(color.withSaturation(saturation).withValue(value));
        }

        return GestureDetector(
          key: const ValueKey('app-hsv-color-picker-field'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => update(details.localPosition),
          onPanStart: (details) => update(details.localPosition),
          onPanUpdate: (details) => update(details.localPosition),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: HSVColor.fromAHSV(1, color.hue, 1, 1).toColor(),
                    ),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.transparent],
                        ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: color.saturation * size.width - _ColorThumb.diameter / 2,
                top: (1 - color.value) * size.height - _ColorThumb.diameter / 2,
                child: _ColorThumb(color: color.toColor()),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HueSlider extends StatelessWidget {
  const _HueSlider({required this.color, required this.onChanged});

  final HSVColor color;
  final ValueChanged<HSVColor> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void update(Offset position) {
          final hue = (position.dx / width).clamp(0.0, 1.0) * 360;
          onChanged(color.withHue(hue));
        }

        return GestureDetector(
          key: const ValueKey('app-hsv-color-picker-hue'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => update(details.localPosition),
          onPanStart: (details) => update(details.localPosition),
          onPanUpdate: (details) => update(details.localPosition),
          child: SizedBox(
            height: 48,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                const Positioned.fill(
                  top: 12,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(100)),
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFF0000),
                          Color(0xFFFFFF00),
                          Color(0xFF00FF00),
                          Color(0xFF00FFFF),
                          Color(0xFF0000FF),
                          Color(0xFFFF00FF),
                          Color(0xFFFF0000),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: (color.hue / 360) * width - _ColorThumb.diameter / 2,
                  child: _ColorThumb(
                    color: HSVColor.fromAHSV(1, color.hue, 1, 1).toColor(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ColorThumb extends StatelessWidget {
  const _ColorThumb({required this.color});

  static const diameter = 28.0;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x52000000), blurRadius: 4)],
      ),
      child: const SizedBox.square(dimension: diameter),
    );
  }
}
