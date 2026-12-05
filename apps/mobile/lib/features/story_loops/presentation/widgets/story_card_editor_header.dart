// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_back_button.dart';
import 'story_card_editor_style.dart';

class StoryCardEditorHeader extends StatelessWidget {
  const StoryCardEditorHeader({
    super.key,
    required this.canSave,
    required this.isSaving,
    required this.onBackPressed,
    required this.onSavePressed,
    this.tools,
  });

  final bool canSave;
  final bool isSaving;
  final VoidCallback onBackPressed;
  final VoidCallback onSavePressed;
  final Widget? tools;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('story-card-editor-header-surface'),
      height: 56,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: tools == null ? 20 : 8),
        child: Row(
          children: [
            AppBackButton(
              onPressed: onBackPressed,
              color: Colors.white,
              shadows: storyCardEditorControlShadows,
            ),
            Expanded(child: Center(child: tools)),
            SizedBox.square(
              dimension: 48,
              child: IconButton(
                key: const ValueKey('story-card-editor-save'),
                tooltip: '카드 올리기',
                color: Colors.white,
                disabledColor: Colors.white38,
                onPressed: canSave ? onSavePressed : null,
                icon: isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.check_rounded,
                        size: 26,
                        shadows: storyCardEditorControlShadows,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
