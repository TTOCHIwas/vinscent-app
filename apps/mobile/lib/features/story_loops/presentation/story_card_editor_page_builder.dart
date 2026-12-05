import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'story_card_editor_screen.dart';

final storyCardEditorPageBuilderProvider = Provider<WidgetBuilder>(
  (ref) =>
      (_) => const StoryCardEditorScreen(),
);
