// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../presentation/widgets/app_glass_surface.dart';
import 'app_drawing_style_controls.dart';
import 'app_drawing_toolbar.dart';

class AppDrawingControlsPanel extends StatelessWidget {
  const AppDrawingControlsPanel({
    super.key,
    required this.toolbar,
    required this.controls,
  });

  static const height =
      AppDrawingToolbar.height + 1 + AppDrawingStyleControls.height;
  static const margin = 12.0;

  final AppDrawingToolbar toolbar;
  final Widget controls;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: AppGlassSurface(
      brightness: Brightness.dark,
      cornerRadius: 32,
      clipChild: false,
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            toolbar,
            const Divider(height: 1, thickness: .5, color: Color(0x1AFFFFFF)),
            controls,
          ],
        ),
      ),
    ),
  );
}
