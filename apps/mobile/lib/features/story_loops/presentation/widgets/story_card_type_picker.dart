// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_glass_selection.dart';
import '../../data/story_card_type.dart';
import 'story_card_editor_picker.dart';
import 'story_card_picker_surface.dart';
import 'story_card_type_icon.dart';

class StoryCardTypePicker extends StatelessWidget {
  const StoryCardTypePicker({
    super.key,
    required this.selectedType,
    required this.onSelected,
    required this.keyPrefix,
  });

  final StoryCardType selectedType;
  final ValueChanged<StoryCardType> onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return StoryCardPickerSurface(
      isControlSurface: true,
      child: SizedBox(
        height: storyCardTypePickerHeight,
        child: StoryCardTypeOptions(
          selectedType: selectedType,
          onSelected: onSelected,
          keyPrefix: keyPrefix,
        ),
      ),
    );
  }
}

class StoryCardTypeOptions extends StatelessWidget {
  const StoryCardTypeOptions({
    super.key,
    this.showLabels = false,
    required this.selectedType,
    required this.onSelected,
    required this.keyPrefix,
  });

  final bool showLabels;
  final StoryCardType selectedType;
  final ValueChanged<StoryCardType> onSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return AppGlassSelection(
      selectedIndex: StoryCardType.editorOrder.indexOf(selectedType),
      children: [
        for (final type in StoryCardType.editorOrder)
          _StoryCardTypeButton(
            key: ValueKey(
              '$keyPrefix-${type.storageValue.replaceAll('_', '-')}',
            ),
            type: type,
            showLabel: showLabels,
            isSelected: type == selectedType,
            onPressed: () => onSelected(type),
          ),
      ],
    );
  }
}

class _StoryCardTypeButton extends StatelessWidget {
  const _StoryCardTypeButton({
    super.key,
    required this.type,
    required this.showLabel,
    required this.isSelected,
    required this.onPressed,
  });

  final StoryCardType type;
  final bool showLabel;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: type.displayName,
      excludeFromSemantics: true,
      child: showLabel
          ? StoryCardEditorChoice(
              label: type.displayName,
              selected: isSelected,
              onPressed: onPressed,
              iconBuilder: (color) =>
                  StoryCardTypeIcon(type: type, color: color, outlined: true),
            )
          : AppGlassSelectionButton(
              selected: isSelected,
              label: type.displayName,
              onPressed: onPressed,
              child: Center(
                child: StoryCardTypeIcon(
                  type: type,
                  size: 30,
                  color: Colors.white,
                ),
              ),
            ),
    );
  }
}
