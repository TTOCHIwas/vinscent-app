// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/presentation/navigation/app_interactive_page_entrance.dart';
import '../../../core/presentation/navigation/app_left_page.dart';

const storyCardEditorLocation = '/home/story';
const storyCardEditorSwipeRightLocation =
    '$storyCardEditorLocation?entry=home-swipe-right';

Page<void> buildStoryCardEditorPage({
  required LocalKey key,
  required Uri uri,
  required Widget child,
  AppPageEntrance? entrance,
}) => AppLeftPage<void>(
  key: key,
  name: uri.path,
  enteredInteractively: entrance != null,
  child: entrance?.child ?? child,
);
