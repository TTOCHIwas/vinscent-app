// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../account/application/account_deletion_controller.dart';
import '../../account/presentation/account_deletion_copy.dart';
import '../../auth/application/auth_controller.dart';
import '../../profile/application/profile_controller.dart';
import 'widgets/settings_group.dart';
import 'widgets/settings_page_layout.dart';

class AccountSettingsScreen extends ConsumerStatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  ConsumerState<AccountSettingsScreen> createState() =>
      _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends ConsumerState<AccountSettingsScreen> {
  var _isSigningOut = false;

  @override
  Widget build(BuildContext context) {
    final deletionState = ref.watch(accountDeletionControllerProvider);
    final profile = ref.watch(profileControllerProvider);

    return SettingsPageLayout(
      title: '계정',
      grouped: true,
      onBackPressed: () => context.pop(),
      child: SettingsDetailList(
        children: [
          SettingsGroup(
            label: '프로필',
            children: [
              SettingsActionRow(
                key: const Key('account-settings-display-name-action'),
                icon: SettingsIcons.editProfile,
                title: '닉네임',
                subtitle: profile.maybeWhen(
                  data: (profile) => profile?.displayName ?? '프로필을 확인해 주세요',
                  loading: () => '불러오는 중',
                  orElse: () => '프로필을 불러오지 못했어요',
                ),
                enabled:
                    profile.asData?.value != null &&
                    !_isSigningOut &&
                    !deletionState.isDeleting,
                onTap: () => context.push('/settings/account/nickname'),
              ),
            ],
          ),
          SettingsGroup(
            label: '계정 관리',
            children: [
              SettingsActionRow(
                key: const Key('account-settings-sign-out-action'),
                icon: SettingsIcons.signOut,
                title: '로그아웃',
                subtitle: '이 기기에서만 로그아웃해요',
                isLoading: _isSigningOut,
                enabled: !deletionState.isDeleting,
                onTap: _confirmSignOut,
              ),
            ],
          ),
          SettingsGroup(
            label: '데이터',
            children: [
              SettingsActionRow(
                key: const Key('account-settings-delete-action'),
                icon: SettingsIcons.delete,
                title: '계정 삭제',
                subtitle: '계정과 커플의 공유 데이터를 영구 삭제해요',
                isDestructive: true,
                isLoading: deletionState.isDeleting,
                enabled: !_isSigningOut,
                onTap: _confirmDeleteAccount,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: '로그아웃할까요?',
      message: '이 기기의 계정 연결만 해제되고 저장된 데이터는 삭제되지 않아요',
      confirmLabel: '로그아웃',
      isDestructive: false,
    );
    if (!mounted || !confirmed) {
      return;
    }

    setState(() {
      _isSigningOut = true;
    });
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (mounted) {
        _showMessage('로그아웃하지 못했어요. 다시 시도해 주세요');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSigningOut = false;
        });
      }
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: '계정을 삭제할까요?',
      message: sharedAccountDeletionMessage,
      confirmLabel: '계정 삭제',
    );
    if (!mounted || !confirmed) {
      return;
    }

    final deleted = await ref
        .read(accountDeletionControllerProvider.notifier)
        .deleteAccount();
    if (!mounted || deleted) {
      return;
    }

    final failureReason = ref
        .read(accountDeletionControllerProvider)
        .failureReason;
    _showMessage(accountDeletionFailureMessage(failureReason));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
