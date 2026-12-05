// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../presentation/widgets/app_glass_surface.dart';
import '../../presentation/widgets/app_glass_icon_button.dart';

import '../../assets/app_icons.dart';
import '../../presentation/widgets/app_svg_icon.dart';
import '../app_drawing.dart';

class AppDrawingToolbar extends StatelessWidget {
  const AppDrawingToolbar({
    super.key,
    required this.selectedTool,
    required this.isReadOnly,
    required this.canUndo,
    required this.onToolChanged,
    required this.onUndoPressed,
    this.canClear = false,
    this.onClearPressed,
    this.leading,
    this.trailing,
    required this.keyPrefix,
    this.brightness = Brightness.dark,
    this.backgroundColor,
    this.showContrastShadow = false,
    this.embedded = false,
  });

  static const height = 56.0;

  final AppDrawingTool selectedTool;
  final bool isReadOnly;
  final bool canUndo;
  final bool canClear;
  final ValueChanged<AppDrawingTool> onToolChanged;
  final VoidCallback onUndoPressed;
  final VoidCallback? onClearPressed;
  final Widget? leading;
  final Widget? trailing;
  final String keyPrefix;
  final Brightness brightness;
  final Color? backgroundColor;
  final bool showContrastShadow;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final tools = [
      AppDrawingToolButton(
        brightness: brightness,
        showContrastShadow: showContrastShadow,
        buttonKey: ValueKey('$keyPrefix-pen'),
        tooltip: '펜',
        icon: const Icon(Icons.edit),
        isSelected: selectedTool == AppDrawingTool.pen,
        onPressed: isReadOnly ? null : () => onToolChanged(AppDrawingTool.pen),
      ),
      AppDrawingToolButton(
        brightness: brightness,
        showContrastShadow: showContrastShadow,
        buttonKey: ValueKey('$keyPrefix-eraser'),
        tooltip: '지우개',
        icon: const AppSvgIcon(AppIcons.eraser),
        isSelected: selectedTool == AppDrawingTool.eraser,
        onPressed: isReadOnly
            ? null
            : () => onToolChanged(AppDrawingTool.eraser),
      ),
      AppDrawingToolButton(
        brightness: brightness,
        showContrastShadow: showContrastShadow,
        buttonKey: ValueKey('$keyPrefix-undo'),
        tooltip: '되돌리기',
        icon: const Icon(Icons.undo),
        onPressed: !isReadOnly && canUndo ? onUndoPressed : null,
      ),
    ];
    final content = Material(
      key: ValueKey('$keyPrefix-toolbar'),
      color: Colors.transparent,
      child: SizedBox(
        key: ValueKey('$keyPrefix-top-controls'),
        height: height,
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              ?leading,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final gap =
                        ((constraints.maxWidth - tools.length * 48) /
                                (tools.length - 1))
                            .clamp(0.0, 6.0);
                    final row = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < tools.length; i++) ...[
                          if (i > 0) SizedBox(width: gap),
                          tools[i],
                        ],
                      ],
                    );
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: constraints.maxWidth < tools.length * 48
                          ? SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: row,
                            )
                          : row,
                    );
                  },
                ),
              ),
              if (onClearPressed != null) ...[
                const SizedBox(width: 24),
                AppDrawingToolButton(
                  brightness: brightness,
                  showContrastShadow: showContrastShadow,
                  buttonKey: ValueKey('$keyPrefix-clear'),
                  tooltip: '전체 삭제',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: !isReadOnly && canClear ? onClearPressed : null,
                ),
              ],
              ?trailing,
            ],
          ),
        ),
      ),
    );
    return embedded
        ? content
        : AppGlassSurface(
            brightness: brightness,
            cornerRadius: 28,
            child: content,
          );
  }
}

class AppDrawingToolButton extends StatelessWidget {
  const AppDrawingToolButton({
    super.key,
    required this.buttonKey,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.isSelected = false,
    this.brightness = Brightness.dark,
    this.showContrastShadow = false,
  });

  final Key buttonKey;
  final String tooltip;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool isSelected;
  final Brightness brightness;
  final bool showContrastShadow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: showContrastShadow
            ? const [
                BoxShadow(
                  color: Color(0x52000000),
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: SizedBox.square(
        dimension: 48,
        child: AppGlassIconButton(
          buttonKey: buttonKey,
          tooltip: tooltip,
          onPressed: onPressed,
          icon: icon,
          brightness: brightness,
          selected: isSelected,
        ),
      ),
    );
  }
}
