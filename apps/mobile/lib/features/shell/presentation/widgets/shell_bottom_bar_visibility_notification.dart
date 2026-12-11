import 'package:flutter/widgets.dart';

class ShellBottomBarVisibilityNotification extends Notification {
  const ShellBottomBarVisibilityNotification({
    required this.isHidden,
    this.location = '/calendar',
  });

  final bool isHidden;
  final String location;
}
