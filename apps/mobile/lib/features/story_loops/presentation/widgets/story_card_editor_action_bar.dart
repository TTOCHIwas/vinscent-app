// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/presentation/widgets/app_control_surface.dart';
import '../../../../core/presentation/widgets/app_glass_selection.dart';
import '../../application/story_card_editor_session.dart';
import '../../data/story_card_type.dart';
import 'story_card_editor_icon_button.dart';
import 'story_card_type_icon.dart';

class StoryCardEditorActionBar extends StatelessWidget {
  const StoryCardEditorActionBar({
    super.key,
    required this.interactionMode,
    required this.cardType,
    required this.onAddTextPressed,
    required this.onDrawingModePressed,
    required this.onCardTypePressed,
    this.onFilmPressed,
    this.isFilmSelected = false,
    this.isCardTypeSelected = false,
  });

  final StoryCardEditorTool interactionMode;
  final StoryCardType cardType;
  final VoidCallback onAddTextPressed;
  final VoidCallback onDrawingModePressed;
  final VoidCallback onCardTypePressed;
  final VoidCallback? onFilmPressed;
  final bool isFilmSelected;
  final bool isCardTypeSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = onFilmPressed == null ? 3 : 4;
        final gap = constraints.hasBoundedWidth
            ? ((constraints.maxWidth - 8 - count * 48) / (count - 1)).clamp(
                0.0,
                4.0,
              )
            : 4.0;
        final selectedIndex = switch (interactionMode) {
          StoryCardEditorTool.text => 0,
          StoryCardEditorTool.drawing => 1,
          _ when isFilmSelected && onFilmPressed != null => 2,
          _ when isCardTypeSelected => count - 1,
          _ => null,
        };
        return AppControlSurface(
          color: const Color(0x66191919),
          child: SizedBox(
            width: 8 + count * 48 + (count - 1) * gap,
            height: 56,
            child: AppGlassSelection(
              selectedIndex: selectedIndex,
              spacing: gap,
              children: [
                StoryCardEditorIconButton(
                  tooltip: '텍스트 추가',
                  icon: LucideIcons.type,
                  isSelected: interactionMode == StoryCardEditorTool.text,
                  onPressed: onAddTextPressed,
                ),
                StoryCardEditorIconButton(
                  tooltip: '그리기',
                  icon: LucideIcons.brush,
                  isSelected: interactionMode == StoryCardEditorTool.drawing,
                  onPressed: onDrawingModePressed,
                ),
                if (onFilmPressed != null) ...[
                  StoryCardEditorIconButton(
                    key: const ValueKey('story-card-film-tool'),
                    tooltip: '필름',
                    icon: LucideIcons.wandSparkles,
                    isSelected: isFilmSelected,
                    onPressed: onFilmPressed,
                  ),
                ],
                StoryCardEditorIconButton(
                  key: const ValueKey('story-card-type-tool'),
                  tooltip: '카드 유형',
                  iconWidget: StoryCardTypeIcon(type: cardType, outlined: true),
                  isSelected: isCardTypeSelected,
                  onPressed: onCardTypePressed,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
