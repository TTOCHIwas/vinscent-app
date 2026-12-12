// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
  static const holiday = LucideIcons.sun500;
  static const sync = LucideIcons.refreshCw500;
  static const deviceSettings = LucideIcons.settings500;
  static const cleanUp = LucideIcons.eraser500;
  static const relationshipDate = LucideIcons.calendarHeart500;
  static const questionTime = LucideIcons.clock500;
  static const report = LucideIcons.flag500;
  static const disconnect = LucideIcons.unlink500;
  static const reconnect = LucideIcons.link2500;
  static const editProfile = LucideIcons.userRoundPen500;
  static const signOut = LucideIcons.logOut500;
  static const delete = LucideIcons.trash2500;
  static const completed = LucideIcons.circleCheck500;
  static const size = 20.0;
}

class SettingsGroup extends StatelessWidget {
  static const spacing = 20.0;
  static const iconDividerIndent = 58.0;

  const SettingsGroup({
    super.key,
    required this.children,
    this.label,
    this.dividerIndent = 16,
    this.radius = 18,
    this.dividerThickness = .5,
  });

  final String? label;
  final List<Widget> children;
  final double dividerIndent;
  final double radius;
  final double dividerThickness;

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
          borderRadius: BorderRadius.circular(radius),
          child: Material(
            color: AppColors.settingsSurface,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < children.length; index++) ...[
                  children[index],
                  if (index < children.length - 1)
                    Divider(
                      height: dividerThickness,
                      thickness: dividerThickness,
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
    required this.iconData,
    this.selected = false,
  });

  final IconData iconData;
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
                  _SettingsRowIcon(iconData),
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
}

class SettingsToggleRow extends StatelessWidget {
  const SettingsToggleRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.icon,
    this.subtitle,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: SwitchListTile.adaptive(
        secondary: switch (icon) {
          final icon? => _SettingsRowIcon(icon),
          null => null,
        },
        minLeadingWidth: 30,
        horizontalTitleGap: 12,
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
    final action = actionLabel;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16 + ShellFloatingDockScope.pageInsetsOf(context).right,
          12,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final label = _SettingsRowLabel(title: title, subtitle: subtitle);
            final button = action == null
                ? null
                : TextButton(onPressed: onActionPressed, child: Text(action));
            final stackAction =
                button != null &&
                !isActionLoading &&
                constraints.maxWidth <
                    300 * MediaQuery.textScalerOf(context).scale(14) / 14;

            return Row(
              children: [
                _SettingsRowIcon(icon),
                const SizedBox(width: 12),
                Expanded(
                  child: stackAction
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [label, button],
                        )
                      : label,
                ),
                if (isActionLoading)
                  const Padding(
                    padding: EdgeInsets.only(left: 12),
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (button != null && !stackAction)
                  button
                else if (showCompleted)
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Icon(
                      SettingsIcons.completed,
                      size: SettingsIcons.size,
                      color: completedColor,
                    ),
                  ),
              ],
            );
          },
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
    required this.icon,
    this.subtitle,
    this.isDestructive = false,
    this.isLoading = false,
    this.enabled = true,
  });

  final String title;
  final IconData icon;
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
    final titleColor = isEnabled ? actionColor : AppColors.textMuted;

    return Semantics(
      button: true,
      enabled: isEnabled,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        splashColor: AppColors.settingsPressed,
        highlightColor: AppColors.settingsPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16 + ShellFloatingDockScope.pageInsetsOf(context).right,
              12,
            ),
            child: Row(
              children: [
                _SettingsRowIcon(icon, color: titleColor),
                const SizedBox(width: 12),
                Expanded(
                  child: _SettingsRowLabel(
                    title: title,
                    subtitle: subtitle,
                    titleColor: titleColor,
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
                    color: isDestructive ? titleColor : AppColors.textMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsRowIcon extends StatelessWidget {
  const _SettingsRowIcon(this.icon, {this.color = AppColors.textPrimary});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.settingsIconBackground,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(icon, size: SettingsIcons.size, color: color),
    );
  }
}

class _SettingsRowLabel extends StatelessWidget {
  const _SettingsRowLabel({
    required this.title,
    this.subtitle,
    this.titleColor = AppColors.textPrimary,
  });

  final String title;
  final String? subtitle;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppTextStyles.homeBody.copyWith(color: titleColor)),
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
    );
  }
}
