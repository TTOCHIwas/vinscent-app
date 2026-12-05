import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/app_glass_selection.dart';

import '../../../../core/theme/app_typography.dart';
import '../../data/story_card_camera_effect.dart';
import '../../data/story_card_film_look.dart';
import 'story_card_picker_surface.dart';

enum _StoryCardCameraStyleTab { film, effect }

class StoryCardCameraStyleSelector extends StatefulWidget {
  const StoryCardCameraStyleSelector({
    super.key,
    required this.selectedFilmLook,
    required this.selectedEffect,
    required this.isEffectLoading,
    required this.onFilmLookChanged,
    required this.onEffectChanged,
  });

  final StoryCardFilmLook selectedFilmLook;
  final StoryCardCameraEffect selectedEffect;
  final bool isEffectLoading;
  final ValueChanged<StoryCardFilmLook> onFilmLookChanged;
  final ValueChanged<StoryCardCameraEffect> onEffectChanged;

  @override
  State<StoryCardCameraStyleSelector> createState() =>
      _StoryCardCameraStyleSelectorState();
}

class _StoryCardCameraStyleSelectorState
    extends State<StoryCardCameraStyleSelector> {
  var _tab = _StoryCardCameraStyleTab.film;

  @override
  Widget build(BuildContext context) {
    return StoryCardPickerSurface(
      isControlSurface: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 56,
            child: AppGlassSelection(
              selectedIndex: _tab.index,
              children: [
                _StyleTabButton(
                  key: const ValueKey('story-card-style-film-tab'),
                  label: '필름',
                  isSelected: _tab == _StoryCardCameraStyleTab.film,
                  onPressed: () =>
                      setState(() => _tab = _StoryCardCameraStyleTab.film),
                ),
                _StyleTabButton(
                  key: const ValueKey('story-card-style-effect-tab'),
                  label: '효과',
                  isSelected: _tab == _StoryCardCameraStyleTab.effect,
                  onPressed: () =>
                      setState(() => _tab = _StoryCardCameraStyleTab.effect),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5, color: Color(0x1AFFFFFF)),
          SizedBox(
            height: 58,
            child: _tab == _StoryCardCameraStyleTab.film
                ? AppGlassSelection(
                    key: const ValueKey('story-card-film-choices'),
                    selectedIndex: widget.selectedFilmLook.index,
                    children: [
                      for (final look in StoryCardFilmLook.values)
                        _StyleChoiceButton(
                          key: ValueKey('story-card-camera-film-${look.id}'),
                          label: look.label,
                          isSelected: look == widget.selectedFilmLook,
                          onPressed: () => widget.onFilmLookChanged(look),
                        ),
                    ],
                  )
                : AppGlassSelection(
                    key: const ValueKey('story-card-effect-choices'),
                    selectedIndex: widget.selectedEffect.index,
                    children: [
                      for (final effect in StoryCardCameraEffect.values)
                        _StyleChoiceButton(
                          key: ValueKey(
                            'story-card-camera-effect-${effect.id}',
                          ),
                          label: effect.label,
                          isSelected: effect == widget.selectedEffect,
                          isLoading:
                              widget.isEffectLoading &&
                              effect == StoryCardCameraEffect.coupleCharacter,
                          onPressed: widget.isEffectLoading
                              ? null
                              : () => widget.onEffectChanged(effect),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _StyleTabButton extends StatelessWidget {
  const _StyleTabButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AppGlassSelectionButton(
      selected: isSelected,
      label: label,
      onPressed: onPressed,
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xB3FFFFFF),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            height: AppTypography.bodyLineHeight,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class _StyleChoiceButton extends StatelessWidget {
  const _StyleChoiceButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return AppGlassSelectionButton(
      selected: isSelected,
      label: label,
      onPressed: onPressed,
      child: Center(
        child: isLoading
            ? const SizedBox.square(
                dimension: 15,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 1.5,
                ),
              )
            : Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xB3FFFFFF),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  height: AppTypography.bodyLineHeight,
                  letterSpacing: 0,
                ),
              ),
      ),
    );
  }
}
