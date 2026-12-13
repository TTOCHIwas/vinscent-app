// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../core/presentation/widgets/app_glass_bottom_sheet.dart';
import '../../../core/presentation/widgets/app_sheet_content.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/application/auth_controller.dart';
import '../application/account_deletion_controller.dart';
import '../application/account_deletion_providers.dart';
import 'account_deletion_copy.dart';

enum _Action { switchAccount, delete }

class SetupAccountButton extends StatefulWidget {
  const SetupAccountButton({
    super.key,
    this.enabled = true,
    this.connected = false,
  });

  final bool enabled;
  final bool connected;

  @override
  State<SetupAccountButton> createState() => _SetupAccountButtonState();
}

class _SetupAccountButtonState extends State<SetupAccountButton> {
  bool _busy = false;
  String? _error;

  Future<void> _open() async {
    if (_busy || !widget.enabled) return;
    FocusScope.of(context).unfocus();
    final container = ProviderScope.containerOf(context, listen: false);
    final user = container.refresh(accountCurrentUserIdProvider);
    final label = container.refresh(accountLoginLabelProvider);
    final action = await showAppGlassBottomSheet<_Action>(
      context: context,
      builder: (sheet) => Material(
        color: AppColors.background.withValues(alpha: .86),
        child: AppSheetContent(
          title: const Text(
            '계정 관리',
            style: TextStyle(fontFamily: AppTypography.fontFamily),
          ),
          description: label,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: const Text('다른 계정으로 로그인'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(sheet, _Action.switchAccount),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('계정 삭제'),
                textColor: Colors.red.shade800,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(sheet, _Action.delete),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheet),
                child: const Text('닫기'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null || !widget.enabled) return;

    final deleting = action == _Action.delete;
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: deleting ? '계정을 삭제할까요?' : '다른 계정으로 로그인할까?',
      message: deleting
          ? (widget.connected
                ? sharedAccountDeletionMessage
                : personalAccountDeletionMessage)
          : '이 기기에서 로그아웃하고 로그인 화면으로 돌아가요. 저장된 데이터는 삭제되지 않아요.',
      confirmLabel: deleting ? '계정 삭제' : '로그아웃',
      isDestructive: deleting,
    );
    if (!mounted || !confirmed || !widget.enabled || _busy) return;
    if (user != container.refresh(accountCurrentUserIdProvider)) {
      setState(() => _error = '로그인한 계정이 바뀌었어요. 다시 확인해 주세요.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    // Keep the setup form from submitting while the account changes.
    final navigator = Navigator.of(context, rootNavigator: true);
    final progress = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    navigator.push(progress);
    String? error;
    try {
      if (deleting) {
        final deleted = await container
            .read(accountDeletionControllerProvider.notifier)
            .deleteAccount();
        if (!deleted && mounted) {
          error = accountDeletionFailureMessage(
            container.read(accountDeletionControllerProvider).failureReason,
          );
        }
      } else {
        await container.read(authControllerProvider.notifier).signOut();
      }
    } catch (_) {
      error = deleting
          ? accountDeletionFailureMessage(null)
          : '로그아웃하지 못했어요. 다시 시도해 주세요';
    } finally {
      if (navigator.mounted && progress.isActive) {
        navigator.removeRoute(progress);
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (_error case final message?)
        Text(message, style: AppTextStyles.compactError),
      TextButton(
        onPressed: widget.enabled && !_busy ? _open : null,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textMuted,
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 14,
            height: 1.3,
          ),
        ),
        child: const Text('계정 관리'),
      ),
    ],
  );
}
