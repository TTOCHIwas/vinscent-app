// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/presentation/widgets/app_svg_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../shell/presentation/widgets/shell_floating_dock_scope.dart';

abstract final class SettingsIcons {
  static const notifications = LucideIcons.bell500;
  static const calendar = LucideIcons.calendarDays500;
  static const character = LucideIcons.palette500;
  static const couple = LucideIcons.heart500;
  static const account = LucideIcons.circleUserRound500;
  static const blocked = LucideIcons.userRoundMinus500;
  static const privacy = LucideIcons.shieldCheck500;
  static const terms = LucideIcons.fileText500;
  static const support = LucideIcons.headset500;
  static const archive = LucideIcons.bookmark500;
  static const size = 20.0;
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.children,
    this.label,
    this.dividerIndent = 16,
  }) : _menu = false;

  const SettingsGroup.menu({
    super.key,
    required this.label,
    required this.children,
  }) : dividerIndent = 58,
       _menu = true;

  final String? label;
  final List<Widget> children;
  final double dividerIndent;
  final bool _menu;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label case final label?) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              label,
              style: AppTextStyles.homeCharacterLabel.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(_menu ? 18 : 8),
          child: Material(
            color: AppColors.settingsSurface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < children.length; index++) ...[
                  children[index],
                  if (index < children.length - 1)
                    Divider(
                      height: _menu ? .5 : 1,
                      thickness: _menu ? .5 : 1,
                      indent: dividerIndent,
                      color: AppColors.settingsDivider,
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SettingsNavigationRow extends StatelessWidget {
  const SettingsNavigationRow({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.iconData,
    this.selected = false,
  }) : assert(
         (icon == null) != (iconData == null),
         'Provide exactly one icon source.',
       );

  final String? icon;
  final IconData? iconData;
  final bool selected;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected ? true : null,
      child: Ink(
        color: selected ? AppColors.settingsPressed : null,
        child: InkWell(
          onTap: onTap,
          splashColor: AppColors.settingsPressed,
          highlightColor: AppColors.settingsPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.settingsIconBackground,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: _buildIcon(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(title, style: AppTextStyles.homeBody)),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 24,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    final assetPath = icon;
    if (assetPath != null) {
      return AppSvgIcon(assetPath, size: 18, color: AppColors.textPrimary);
    }
    return Icon(
      iconData,
      size: SettingsIcons.size,
      color: AppColors.textPrimary,
    );
  }
}

class SettingsToggleRow extends StatelessWidget {
  const SettingsToggleRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.only(
          left: 16,
          right: 16 + ShellFloatingDockScope.pageInsetsOf(context).right,
        ),
        activeTrackColor: AppColors.controlActive,
        activeThumbColor: AppColors.onControlActive,
        title: Text(title, style: AppTextStyles.homeBody),
        subtitle: switch (subtitle) {
          final subtitle? => Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle,
              style: AppTextStyles.homeCharacterLabel.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          null => null,
        },
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class SettingsStatusRow extends StatelessWidget {
  const SettingsStatusRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onActionPressed,
    this.isActionLoading = false,
    this.showCompleted = false,
    this.completedColor = AppColors.textMuted,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onActionPressed;
  final bool isActionLoading;
  final bool showCompleted;
  final Color completedColor;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          12 + ShellFloatingDockScope.pageInsetsOf(context).right,
          12,
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.settingsIconBackground,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                icon,
                size: SettingsIcons.size,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: AppTextStyles.homeBody),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.homeCharacterLabel.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (isActionLoading)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (actionLabel case final actionLabel?)
              TextButton(onPressed: onActionPressed, child: Text(actionLabel))
            else if (showCompleted)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.check_circle_outline_rounded,
                  size: 22,
                  color: completedColor,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SettingsActionRow extends StatelessWidget {
  const SettingsActionRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.isDestructive = false,
    this.isLoading = false,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final actionColor = isDestructive
        ? Theme.of(context).colorScheme.error
        : AppColors.textPrimary;
    final isEnabled = enabled && !isLoading;

    return Semantics(
      button: true,
      enabled: isEnabled,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        splashColor: AppColors.settingsPressed,
        highlightColor: AppColors.settingsPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16 + ShellFloatingDockScope.pageInsetsOf(context).right,
              12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.homeBody.copyWith(
                          color: isEnabled ? actionColor : AppColors.textMuted,
                        ),
                      ),
                      if (subtitle case final subtitle?) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTextStyles.homeCharacterLabel.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (isLoading)
                  SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: actionColor,
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 24,
                    color: isEnabled ? actionColor : AppColors.textMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
