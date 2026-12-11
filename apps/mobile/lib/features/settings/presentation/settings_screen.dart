// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/assets/app_icons.dart';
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

  @override
  Widget build(BuildContext context) {
    return SettingsPageLayout(
      title: '설정',
      onBackPressed: () {
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go('/home');
      },
      child: AppLandscapeListDetail(
        entries: const [
          AppLandscapeEntry(
            id: 'notifications',
            title: '알림 설정',
            detail: SettingsDetailScope(child: NotificationSettingsScreen()),
          ),
          AppLandscapeEntry(
            id: 'calendar',
            title: '캘린더 설정',
            detail: SettingsDetailScope(child: CalendarSettingsScreen()),
          ),
          AppLandscapeEntry(
            id: 'couple',
            title: '커플 설정',
            detail: SettingsDetailScope(child: CoupleSettingsScreen()),
          ),
          AppLandscapeEntry(
            id: 'account',
            title: '계정 관리',
            detail: SettingsDetailScope(child: AccountSettingsScreen()),
          ),
          AppLandscapeEntry(
            id: 'blocked',
            title: '차단한 사용자',
            detail: SettingsDetailScope(child: BlockedUsersScreen()),
          ),
        ],
        footer: Column(
          children: [
            ListTile(
              title: const Text('캐릭터 꾸미기'),
              onTap: () => context.push('/settings/character'),
            ),
            ListTile(
              title: const Text('개인정보처리방침'),
              onTap: () =>
                  _openPolicyDocument(context, policyDocumentLinks.privacy),
            ),
            ListTile(
              title: const Text('서비스 이용약관'),
              onTap: () =>
                  _openPolicyDocument(context, policyDocumentLinks.terms),
            ),
            ListTile(
              title: const Text('고객지원'),
              onTap: () =>
                  _openPolicyDocument(context, policyDocumentLinks.support),
            ),
          ],
        ),
        fallback: AppPortraitSectionList(
          padding: ShellFloatingDockScope.pageInsetsOf(context),
          children: [
            SettingsGroup(
              key: const Key('settings-group-notifications'),
              label: '알림',
              dividerIndent: 58,
              children: [
                SettingsNavigationRow(
                  key: const Key('settings-row-notifications'),
                  icon: AppIcons.alarm,
                  title: '알림 설정',
                  onTap: () => context.push('/settings/notifications'),
                ),
                SettingsNavigationRow(
                  key: const Key('settings-row-calendar'),
                  icon: AppIcons.calendar,
                  title: '캘린더 설정',
                  onTap: () => context.push('/settings/calendar'),
                ),
              ],
            ),
            SettingsGroup(
              key: const Key('settings-group-couple'),
              label: '커플',
              dividerIndent: 58,
              children: [
                SettingsNavigationRow(
                  key: const Key('settings-row-character'),
                  icon: AppIcons.user,
                  title: '캐릭터 꾸미기',
                  onTap: () => context.push('/settings/character'),
                ),
                SettingsNavigationRow(
                  key: const Key('settings-row-couple'),
                  icon: AppIcons.heart,
                  title: '커플 설정',
                  onTap: () => context.push('/settings/couple'),
                ),
              ],
            ),
            SettingsGroup(
              key: const Key('settings-group-safety'),
              label: '안전',
              dividerIndent: 58,
              children: [
                SettingsNavigationRow(
                  key: const Key('settings-row-blocked-users'),
                  icon: AppIcons.user,
                  title: '차단한 사용자',
                  onTap: () => context.push('/settings/blocked-users'),
                ),
              ],
            ),
            SettingsGroup(
              key: const Key('settings-group-account'),
              label: '계정',
              dividerIndent: 58,
              children: [
                SettingsNavigationRow(
                  key: const Key('settings-row-account'),
                  icon: AppIcons.user,
                  title: '계정 관리',
                  onTap: () => context.push('/settings/account'),
                ),
              ],
            ),
            SettingsGroup(
              key: const Key('settings-group-policy'),
              label: '서비스 정보',
              dividerIndent: 58,
              children: [
                SettingsNavigationRow(
                  key: const Key('settings-row-privacy'),
                  iconData: LucideIcons.shieldCheck,
                  title: '개인정보처리방침',
                  onTap: () =>
                      _openPolicyDocument(context, policyDocumentLinks.privacy),
                ),
                SettingsNavigationRow(
                  key: const Key('settings-row-terms'),
                  iconData: LucideIcons.fileText,
                  title: '서비스 이용약관',
                  onTap: () =>
                      _openPolicyDocument(context, policyDocumentLinks.terms),
                ),
                SettingsNavigationRow(
                  key: const Key('settings-row-support'),
                  iconData: LucideIcons.lifeBuoy,
                  title: '고객지원',
                  onTap: () =>
                      _openPolicyDocument(context, policyDocumentLinks.support),
                ),
              ],
            ),
          ],
        ),
      ),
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
