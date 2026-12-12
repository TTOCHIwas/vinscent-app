// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../core/presentation/layout/app_landscape_list_detail.dart';
import 'notification_settings_screen.dart';
import 'calendar_settings_screen.dart';
import 'couple_settings_screen.dart';
import 'account_settings_screen.dart';
import 'blocked_users_screen.dart';
import '../application/policy_document_links.dart';
import '../data/policy_document_launcher.dart';
import 'widgets/settings_group.dart';
import '../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import 'widgets/settings_page_layout.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    this.policyDocumentLinks = PolicyDocumentLinks.configured,
    this.policyDocumentLauncher = const UrlLauncherPolicyDocumentLauncher(),
  });

  final PolicyDocumentLinks policyDocumentLinks;
  final PolicyDocumentLauncher policyDocumentLauncher;

  static const _notifications = AppLandscapeEntry(
    id: 'notifications',
    title: '알림',
    detail: SettingsDetailScope(child: NotificationSettingsScreen()),
  );
  static const _calendar = AppLandscapeEntry(
    id: 'calendar',
    title: '캘린더',
    detail: SettingsDetailScope(child: CalendarSettingsScreen()),
  );
  static const _couple = AppLandscapeEntry(
    id: 'couple',
    title: '커플 설정',
    detail: SettingsDetailScope(child: CoupleSettingsScreen()),
  );
  static const _account = AppLandscapeEntry(
    id: 'account',
    title: '계정 관리',
    detail: SettingsDetailScope(child: AccountSettingsScreen()),
  );
  static const _blocked = AppLandscapeEntry(
    id: 'blocked',
    title: '차단한 사용자',
    detail: SettingsDetailScope(child: BlockedUsersScreen()),
  );

  @override
  Widget build(BuildContext context) {
    return SettingsPageLayout(
      title: '설정',
      grouped: true,
      onBackPressed: () {
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go('/home');
      },
      child: AppLandscapeListDetail(
        entries: const [_notifications, _calendar, _couple, _account, _blocked],
        listBuilder: (selectedId, select) =>
            _menu(context, selectedId: selectedId, select: select),
        fallback: _menu(context),
      ),
    );
  }

  Widget _menu(
    BuildContext context, {
    String? selectedId,
    ValueChanged<String>? select,
  }) {
    Widget detailRow(AppLandscapeEntry entry, IconData icon, {String? route}) {
      final path = route ?? entry.id;
      return SettingsNavigationRow(
        key: select == null
            ? Key('settings-row-$path')
            : ValueKey('landscape-entry-${entry.id}'),
        iconData: icon,
        title: entry.title,
        selected: entry.id == selectedId,
        onTap: () {
          if (select != null) {
            select(entry.id);
          } else {
            context.push('/settings/$path');
          }
        },
      );
    }

    return AppPortraitSectionList(
      spacing: SettingsGroup.spacing,
      padding: select == null
          ? ShellFloatingDockScope.pageInsetsOf(context)
          : const EdgeInsets.only(bottom: 24),
      children: [
        SettingsGroup(
          key: const Key('settings-group-notifications'),
          label: '앱 설정',
          dividerIndent: SettingsGroup.iconDividerIndent,
          children: [
            detailRow(_notifications, SettingsIcons.notifications),
            detailRow(_calendar, SettingsIcons.calendar),
          ],
        ),
        SettingsGroup(
          key: const Key('settings-group-couple'),
          label: '커플',
          dividerIndent: SettingsGroup.iconDividerIndent,
          children: [
            SettingsNavigationRow(
              key: const Key('settings-row-character'),
              iconData: SettingsIcons.character,
              title: '캐릭터 꾸미기',
              onTap: () => context.push('/settings/character'),
            ),
            detailRow(_couple, SettingsIcons.couple),
          ],
        ),
        SettingsGroup(
          key: const Key('settings-group-account'),
          label: '계정 및 안전',
          dividerIndent: SettingsGroup.iconDividerIndent,
          children: [
            detailRow(_account, SettingsIcons.account),
            detailRow(_blocked, SettingsIcons.blocked, route: 'blocked-users'),
          ],
        ),
        SettingsGroup(
          key: const Key('settings-group-policy'),
          label: '서비스 정보',
          dividerIndent: SettingsGroup.iconDividerIndent,
          children: [
            SettingsNavigationRow(
              key: const Key('settings-row-privacy'),
              iconData: SettingsIcons.privacy,
              title: '개인정보처리방침',
              onTap: () =>
                  _openPolicyDocument(context, policyDocumentLinks.privacy),
            ),
            SettingsNavigationRow(
              key: const Key('settings-row-terms'),
              iconData: SettingsIcons.terms,
              title: '서비스 이용약관',
              onTap: () =>
                  _openPolicyDocument(context, policyDocumentLinks.terms),
            ),
            SettingsNavigationRow(
              key: const Key('settings-row-support'),
              iconData: SettingsIcons.support,
              title: '고객지원',
              onTap: () =>
                  _openPolicyDocument(context, policyDocumentLinks.support),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openPolicyDocument(BuildContext context, Uri? uri) async {
    if (uri == null) {
      _showMessage(context, '페이지를 준비하고 있어요');
      return;
    }

    try {
      final launched = await policyDocumentLauncher.launch(uri);
      if (!launched && context.mounted) {
        _showMessage(context, '페이지를 열지 못했어요');
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, '페이지를 열지 못했어요');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
