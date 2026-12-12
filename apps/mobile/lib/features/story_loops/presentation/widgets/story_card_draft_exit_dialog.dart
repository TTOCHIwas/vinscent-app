// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../../core/presentation/widgets/app_glass_alert_dialog.dart';
import '../../../../core/theme/app_theme.dart';

enum StoryCardDraftExitAction { saveDraft, discard, continueEditing }

Future<StoryCardDraftExitAction?> showStoryCardDraftExitDialog({
  required BuildContext context,
}) => showAppGlassDialog<StoryCardDraftExitAction>(
  context: context,
  useRootNavigator: true,
  barrierDismissible: true,
  isDestructive: true,
  builder: (_) =>
      Theme(data: AppTheme.dark, child: const StoryCardDraftExitDialog()),
);

class StoryCardDraftExitDialog extends StatelessWidget {
  const StoryCardDraftExitDialog({super.key});

  @override
  Widget build(BuildContext context) => AppConfirmationDialog.choices(
    dialogKey: const ValueKey('story-card-draft-exit-dialog'),
    title: '임시 저장할까요?',
    message: '저장하지 않은 변경 내용이 사라져요.',
    options: [
      AppConfirmationOption(
        label: '임시 저장',
        buttonKey: const ValueKey('story-card-draft-exit-save'),
        onPressed: () =>
            Navigator.of(context).pop(StoryCardDraftExitAction.saveDraft),
      ),
      AppConfirmationOption(
        label: '버리기',
        isDestructive: true,
        buttonKey: const ValueKey('story-card-draft-exit-discard'),
        onPressed: () =>
            Navigator.of(context).pop(StoryCardDraftExitAction.discard),
      ),
      AppConfirmationOption(
        label: '계속 수정',
        buttonKey: const ValueKey('story-card-draft-exit-continue'),
        onPressed: () =>
            Navigator.of(context).pop(StoryCardDraftExitAction.continueEditing),
      ),
    ],
  );
}
