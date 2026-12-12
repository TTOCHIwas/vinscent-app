// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_text_styles.dart';

class AppSheetContent extends StatelessWidget {
  const AppSheetContent({
    super.key,
    this.title,
    this.description,
    this.leading,
    this.trailing,
    this.scrollable = true,
    required this.child,
  });

  final Widget? title;
  final String? description;
  final Widget? leading;
  final Widget? trailing;
  final bool scrollable;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final title = this.title;
    final hasActions = leading != null || trailing != null;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.onSurface.withValues(alpha: .22),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: const SizedBox(width: 36, height: 4),
                  ),
                ),
                if (title != null || hasActions) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (hasActions) SizedBox(width: 48, child: leading),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: DefaultTextStyle(
                            style: AppTextStyles.sectionTitle.copyWith(
                              color: colors.onSurface,
                            ),
                            textAlign: TextAlign.center,
                            child: title ?? const SizedBox.shrink(),
                          ),
                        ),
                      ),
                      if (hasActions) SizedBox(width: 48, child: trailing),
                    ],
                  ),
                ],
                if (description case final description?) ...[
                  const SizedBox(height: 8),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.homeCharacterLabel.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Flexible(
            fit: FlexFit.loose,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: scrollable ? SingleChildScrollView(child: child) : child,
            ),
          ),
        ],
      ),
    );
  }
}
