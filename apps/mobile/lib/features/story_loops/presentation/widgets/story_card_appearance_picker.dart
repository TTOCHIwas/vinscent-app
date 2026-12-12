// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/story_card_appearance.dart';
import '../../data/story_card_type.dart';
import 'story_card_editor_picker.dart';
import 'story_card_editor_style.dart';
import 'story_card_type_picker.dart';

class StoryCardAppearancePicker extends StatelessWidget {
  const StoryCardAppearancePicker({
    super.key,
    required this.selectedType,
    required this.selectedBackgroundColor,
    required this.onTypeSelected,
    required this.onBackgroundColorSelected,
    required this.onCustomColorPressed,
    required this.typeKeyPrefix,
    required this.backgroundKeyPrefix,
  });

  final StoryCardType selectedType;
  final Color selectedBackgroundColor;
  final ValueChanged<StoryCardType> onTypeSelected;
  final ValueChanged<Color> onBackgroundColorSelected;
  final VoidCallback onCustomColorPressed;
  final String typeKeyPrefix;
  final String backgroundKeyPrefix;

  @override
  Widget build(BuildContext context) {
    return StoryCardEditorPicker(
      key: const ValueKey('story-card-appearance-picker-surface'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: storyCardFrameRowHeight,
            child: StoryCardTypeOptions(
              showLabels: true,
              selectedType: selectedType,
              onSelected: onTypeSelected,
              keyPrefix: typeKeyPrefix,
            ),
          ),
          const SizedBox(height: storyCardRowGap),
          SizedBox(
            height: storyCardPaletteRowHeight,
            child: _StoryCardBackgroundOptions(
              selectedColor: selectedBackgroundColor,
              onSelected: onBackgroundColorSelected,
              onCustomPressed: onCustomColorPressed,
              keyPrefix: backgroundKeyPrefix,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryCardBackgroundOptions extends StatelessWidget {
  const _StoryCardBackgroundOptions({
    required this.selectedColor,
    required this.onSelected,
    required this.onCustomPressed,
    required this.keyPrefix,
  });

  final Color selectedColor;
  final ValueChanged<Color> onSelected;
  final VoidCallback onCustomPressed;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final isCustom = !storyCardBackgroundColorPalette.contains(selectedColor);
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = storyCardBackgroundColorPalette.length + 1;
        final slotWidth = constraints.maxWidth / count;
        final width = slotWidth < 36 ? 44.0 : slotWidth;
        return Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (index, color)
                        in storyCardBackgroundColorPalette.indexed)
                      _ColorButton(
                        key: ValueKey('$keyPrefix-color-$index'),
                        width: width,
                        color: color,
                        isSelected: selectedColor == color,
                        onPressed: () => onSelected(color),
                      ),
                  ],
                ),
              ),
            ),
            _ColorButton(
              key: ValueKey('$keyPrefix-custom'),
              width: width,
              color: selectedColor,
              isSelected: isCustom,
              onPressed: onCustomPressed,
              custom: true,
            ),
          ],
        );
      },
    );
  }
}

class _ColorButton extends StatelessWidget {
  const _ColorButton({
    super.key,
    required this.width,
    required this.color,
    required this.isSelected,
    required this.onPressed,
    this.custom = false,
  });

  final double width;
  final Color color;
  final bool isSelected;
  final VoidCallback onPressed;
  final bool custom;

  @override
  Widget build(BuildContext context) {
    final fill = custom && !isSelected ? const Color(0xFF252525) : color;
    final dark = fill.computeLuminance() < 0.18;
    return Tooltip(
      message: custom ? '직접 색상 선택' : '배경색 선택',
      child: Semantics(
        button: true,
        selected: isSelected,
        child: InkResponse(
          onTap: onPressed,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          radius: 22,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: width,
            height: storyCardPaletteRowHeight,
            child: Center(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                width: 36,
                height: 36,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.white : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: dark ? Border.all(color: Colors.white54) : null,
                  ),
                  child: custom
                      ? Icon(
                          LucideIcons.palette,
                          size: 18,
                          color: dark ? Colors.white : Colors.black,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
