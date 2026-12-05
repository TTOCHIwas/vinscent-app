import 'package:flutter/widgets.dart';

import '../../../../core/presentation/widgets/app_glass_surface.dart';

class CalendarQuickEventGlass extends StatelessWidget {
  const CalendarQuickEventGlass({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AppGlassSurface(child: child);
}
