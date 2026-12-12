// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_glass_selection.dart';
import '../../data/story_card_film_look.dart';
import 'story_card_editor_picker.dart';
import 'story_card_picker_surface.dart';

class StoryCardFilmLookSelector extends StatelessWidget {
  const StoryCardFilmLookSelector({
    super.key,
    required this.selectedLook,
    required this.onLookChanged,
    required this.keyPrefix,
    this.overPhoto = false,
  });

  final StoryCardFilmLook selectedLook;
  final ValueChanged<StoryCardFilmLook> onLookChanged;
  final String keyPrefix;
  final bool overPhoto;

  @override
  Widget build(BuildContext context) {
    final options = SizedBox(
      height: overPhoto ? 68 : 56,
      child: AppGlassSelection(
        selectedIndex: StoryCardFilmLook.values.indexOf(selectedLook),
        children: [
          for (final look in StoryCardFilmLook.values)
            StoryCardEditorChoice(
              key: ValueKey('$keyPrefix-${look.id}'),
              label: look.label,
              semanticsLabel: '${look.label} 필름',
              selected: look == selectedLook,
              onPressed: () => onLookChanged(look),
            ),
        ],
      ),
    );
    const key = ValueKey('story-card-film-picker-surface');
    if (overPhoto) {
      return StoryCardPickerSurface(
        isControlSurface: true,
        surfaceKey: key,
        child: options,
      );
    }
    return StoryCardEditorPicker(key: key, child: options);
  }
}
