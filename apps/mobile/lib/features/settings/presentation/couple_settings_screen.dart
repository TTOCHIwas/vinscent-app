import 'package:flutter/foundation.dart' show kDebugMode;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../core/presentation/widgets/app_date_picker_sheet.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/presentation/widgets/app_time_picker_sheet.dart';
import '../../couple/application/couple_controller.dart';
import '../../couple/application/question_delivery_time_editor_controller.dart';
import '../../couple/application/relationship_start_date_editor_controller.dart';
import '../../couple/data/couple.dart';
import '../../couple/data/question_delivery_time.dart';
import '../../profile/application/profile_controller.dart';
import '../../safety/data/safety_report.dart';
import '../../safety/application/user_block_service.dart';
import '../../safety/presentation/safety_report_sheet.dart';
import 'widgets/settings_group.dart';
import 'widgets/settings_page_layout.dart';

class CoupleSettingsScreen extends ConsumerStatefulWidget {
  const CoupleSettingsScreen({super.key});

  @override
  ConsumerState<CoupleSettingsScreen> createState() =>
      _CoupleSettingsScreenState();
}

class _CoupleSettingsScreenState extends ConsumerState<CoupleSettingsScreen> {
  var _isProcessing = false;
  _CoupleSetting? _editing;
  var _isSavingSetting = false;

  @override
  Widget build(BuildContext context) {
    final couple = ref.watch(coupleControllerProvider);
    final currentUserId = ref
        .watch(profileControllerProvider)
        .maybeWhen(data: (profile) => profile?.id, orElse: () => null);

    return SettingsPageLayout(
      title: '커플 설정',
      grouped: true,
      onBackPressed: () => context.pop(),
      child: couple.when(
        loading: () => const Center(child: AppLoadingIndicator(radius: 8)),
        error: (error, stackTrace) => SettingsDetailMessage(
          icon: SettingsIcons.couple,
          title: '커플 정보를 불러오지 못했어요.',
          message: '잠시 후 다시 시도해 주세요.',
          onRetry: () => ref.read(coupleControllerProvider.notifier).refresh(),
        ),
        data: (couple) {
          if (couple == null) {
            return const SettingsDetailMessage(
              icon: SettingsIcons.couple,
              title: '연결된 커플이 없어요.',
              message: '커플 연결을 먼저 완료해 주세요.',
            );
          }

          if (couple.isArchivedReadOnly) {
            return _ArchivedCoupleSettingsContent(
              couple: couple,
              isProcessing: _isProcessing,
              onReconnectPressed: _reconnectCouple,
              onDeletePressed: _deleteArchiveNow,
            );
          }

          if (!couple.isActive) {
            return const SettingsDetailMessage(
              icon: SettingsIcons.couple,
              title: '지금은 사용할 수 없어요.',
              message: '커플 연결 상태를 다시 확인해 주세요.',
            );
          }

          final partnerUserId = _partnerUserId(
            couple: couple,
            currentUserId: currentUserId,
          );
          return _ActiveCoupleSettingsContent(
            relationshipStartDate: couple.relationshipStartDate,
            questionDeliveryTime: couple.questionDeliveryTime,
            pendingQuestionDeliveryTime: couple.pendingQuestionDeliveryTime,
            pendingQuestionDeliveryTimeEffectiveDate:
                couple.pendingQuestionDeliveryTimeEffectiveDate,
            isProcessing: _isProcessing,
            editing: _editing,
            isSavingSetting: _isSavingSetting,
            onRelationshipStartDatePressed: () =>
                _editRelationshipStartDate(couple.id),
            onQuestionDeliveryTimePressed: () => _editQuestionTime(couple.id),
            onDisconnectPressed: _disconnectCouple,
            onBlockPartnerPressed: _blockPartner,
            onReportPartnerPressed: partnerUserId == null
                ? null
                : () => _reportPartner(partnerUserId),
          );
        },
      ),
    );
  }

  Future<void> _editRelationshipStartDate(String coupleId) {
    return _editSetting(_CoupleSetting.relationshipDate, () async {
      final provider = relationshipStartDateEditorControllerProvider;
      final subscription = ref.listenManual(provider, (_, _) {});
      try {
        final startingValue = await ref.refresh(provider.future);
        if (!mounted) return;
        final selected = await showAppDatePickerSheet(
          context: context,
          title: '만난 날 선택',
          description: '디데이와 기념일, 캘린더의 시작 기준이 함께 바뀌어요.',
          initialDate: startingValue.originalDate,
          minDate: DateTime(1900),
          maxDate: startingValue.latestAllowedDate,
        );
        if (!mounted || selected == null || !_isSameActiveCouple(coupleId)) {
          return;
        }
        final editor = ref.read(provider.notifier)..selectDate(selected);
        if (ref.read(provider).asData?.value.canSave != true) return;
        await _saveSetting(
          _CoupleSetting.relationshipDate,
          save: editor.save,
          successMessage: '만난 날을 변경했어요.',
          errorMessage: () => ref.read(provider).asData?.value.errorMessage,
        );
      } finally {
        subscription.close();
      }
    });
  }

  Future<void> _editQuestionTime(String coupleId) {
    return _editSetting(_CoupleSetting.questionTime, () async {
      final provider = questionDeliveryTimeEditorControllerProvider;
      final subscription = ref.listenManual(provider, (_, _) {});
      try {
        final startingValue = await ref.refresh(provider.future);
        if (!mounted) return;
        final selected = await showAppTimePickerSheet(
          context: context,
          title: '질문 받을 시간',
          description: '두 사람에게 같은 시간에 질문이 도착하고, 변경한 시간은 다음 날부터 적용돼요.',
          initialTime: TimeOfDay(
            hour: startingValue.savedTime.hour,
            minute: startingValue.savedTime.minute,
          ),
        );
        if (!mounted || selected == null || !_isSameActiveCouple(coupleId)) {
          return;
        }
        final editor = ref.read(provider.notifier)
          ..selectTime(
            QuestionDeliveryTime(hour: selected.hour, minute: selected.minute),
          );
        if (ref.read(provider).asData?.value.canSave != true) return;
        await _saveSetting(
          _CoupleSetting.questionTime,
          save: editor.save,
          successMessage: '다음 날부터 새 질문 시간을 적용해요.',
          errorMessage: () => ref.read(provider).asData?.value.errorMessage,
        );
      } finally {
        subscription.close();
      }
    });
  }

  Future<void> _editSetting(
    _CoupleSetting setting,
    Future<void> Function() edit,
  ) async {
    if (_isProcessing || _editing != null) return;
    setState(() => _editing = setting);
    try {
      await edit();
    } catch (_) {
      if (mounted) _showSettingsMessage(setting.failureMessage);
    } finally {
      if (mounted) {
        setState(() {
          _editing = null;
          _isSavingSetting = false;
        });
      }
    }
  }

  Future<void> _saveSetting(
    _CoupleSetting setting, {
    required Future<bool> Function() save,
    required String successMessage,
    required String? Function() errorMessage,
  }) async {
    setState(() => _isSavingSetting = true);
    final saved = await save();
    if (!mounted) return;
    _showSettingsMessage(
      saved ? successMessage : errorMessage() ?? setting.failureMessage,
    );
  }

  bool _isSameActiveCouple(String coupleId) {
    final current = ref.read(coupleControllerProvider).asData?.value;
    if (current == null || !current.isActive || current.id != coupleId) {
      _showSettingsMessage('커플 연결 상태를 다시 확인해 주세요.');
      return false;
    }
    return true;
  }

  void _showSettingsMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _disconnectCouple() async {
    final shouldProceed = await _confirmAction(
      title: '커플 연결을 해제할까요?',
      content: '연결을 해제해도 답변과 캐릭터 기록은 30일 동안 보관돼요. 보관 기간 안에는 기존 초대 코드 흐름으로 다시 연결할 수 있어요.',
      confirmLabel: '연결 해제',
    );

    if (!mounted || !shouldProceed) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await ref.read(coupleControllerProvider.notifier).disconnectCouple();
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('커플 연결이 해제됐어요.')));
      context.go('/home');
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('커플 연결 해제에 실패했어요.')));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _reportPartner(String partnerUserId) {
    return showSafetyReportSheet(
      context: context,
      target: SafetyReportTarget(
        type: SafetyReportTargetType.partner,
        id: partnerUserId,
      ),
    );
  }

  Future<void> _blockPartner() async {
    final shouldProceed = await _confirmAction(
      title: '상대방을 차단할까요?',
      content:
          '차단하면 커플 연결이 즉시 해제되고 두 사람의 공유 기록은 30일 동안 '
          '서로에게 보이지 않아요. 차단을 해제해도 자동으로 다시 연결되지 않아요.',
      confirmLabel: '차단',
    );

    if (!mounted || !shouldProceed) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await ref.read(userBlockServiceProvider).blockCurrentPartner();
      if (!mounted) {
        return;
      }

      context.go('/couple');
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('상대방을 차단하지 못했어요.')));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _deleteArchiveNow() async {
    final shouldProceed = await _confirmAction(
      title: '보관 데이터를 지금 삭제할까요?',
      content: '삭제하면 커플, 카드, 답변, 녹음, 캐릭터 데이터가 모두 영구 삭제되고 복구할 수 없어요.',
      confirmLabel: '즉시 삭제',
    );

    if (!mounted || !shouldProceed) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await ref
          .read(coupleControllerProvider.notifier)
          .deleteDisconnectedArchiveNow();
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('보관 데이터를 삭제했어요.')));
      context.go('/couple');
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[couple] Failed to delete archived couple data: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('보관 데이터를 삭제하지 못했어요.')));
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _reconnectCouple() {
    if (_isProcessing) {
      return;
    }

    context.go('/couple');
  }

  Future<bool> _confirmAction({
    required String title,
    required String content,
    required String confirmLabel,
  }) async {
    return showAppConfirmationDialog(
      context: context,
      title: title,
      message: content,
      confirmLabel: confirmLabel,
    );
  }
}

enum _CoupleSetting {
  relationshipDate('만난 날을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.'),
  questionTime('질문 시간을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.');

  const _CoupleSetting(this.failureMessage);

  final String failureMessage;
}

class _ActiveCoupleSettingsContent extends StatelessWidget {
  const _ActiveCoupleSettingsContent({
    required this.relationshipStartDate,
    required this.questionDeliveryTime,
    required this.pendingQuestionDeliveryTime,
    required this.pendingQuestionDeliveryTimeEffectiveDate,
    required this.isProcessing,
    required this.editing,
    required this.isSavingSetting,
    required this.onRelationshipStartDatePressed,
    required this.onQuestionDeliveryTimePressed,
    required this.onDisconnectPressed,
    required this.onBlockPartnerPressed,
    required this.onReportPartnerPressed,
  });

  final DateTime? relationshipStartDate;
  final QuestionDeliveryTime? questionDeliveryTime;
  final QuestionDeliveryTime? pendingQuestionDeliveryTime;
  final DateTime? pendingQuestionDeliveryTimeEffectiveDate;
  final bool isProcessing;
  final _CoupleSetting? editing;
  final bool isSavingSetting;
  final VoidCallback onRelationshipStartDatePressed;
  final VoidCallback onQuestionDeliveryTimePressed;
  final VoidCallback onDisconnectPressed;
  final VoidCallback onBlockPartnerPressed;
  final VoidCallback? onReportPartnerPressed;

  @override
  Widget build(BuildContext context) {
    final canAct = !isProcessing && editing == null;
    return SettingsDetailList(
      children: [
        SettingsGroup(
          label: '연결 상태',
          dividerIndent: SettingsGroup.iconDividerIndent,
          children: [
            const SettingsStatusRow(
              icon: SettingsIcons.couple,
              title: '커플로 연결되어 있어요',
              subtitle: '카드와 답변, 녹음과 캐릭터를 함께 편집할 수 있어요',
              showCompleted: true,
            ),
            if (relationshipStartDate case final relationshipStartDate?)
              SettingsActionRow(
                key: const Key('couple-settings-relationship-date-action'),
                icon: SettingsIcons.relationshipDate,
                title: '만난 날',
                subtitle: _formatDate(relationshipStartDate),
                enabled: canAct,
                isLoading:
                    isSavingSetting &&
                    editing == _CoupleSetting.relationshipDate,
                onTap: onRelationshipStartDatePressed,
              ),
            if (questionDeliveryTime case final questionDeliveryTime?)
              SettingsActionRow(
                key: const Key('couple-settings-question-time-action'),
                icon: SettingsIcons.questionTime,
                title: '질문 시간',
                subtitle: _questionTimeSubtitle(
                  questionDeliveryTime,
                  pendingQuestionDeliveryTime,
                  pendingQuestionDeliveryTimeEffectiveDate,
                ),
                enabled: canAct,
                isLoading:
                    isSavingSetting && editing == _CoupleSetting.questionTime,
                onTap: onQuestionDeliveryTimePressed,
              ),
          ],
        ),
        SettingsGroup(
          label: '안전',
          dividerIndent: SettingsGroup.iconDividerIndent,
          children: [
            if (onReportPartnerPressed case final onReportPartnerPressed?)
              SettingsActionRow(
                key: const Key('couple-settings-report-partner-action'),
                icon: SettingsIcons.report,
                title: '상대방 신고',
                subtitle: '문제가 있는 행동을 비공개로 알려주세요',
                enabled: canAct,
                onTap: onReportPartnerPressed,
              ),
            SettingsActionRow(
              key: const Key('couple-settings-block-partner-action'),
              icon: SettingsIcons.blocked,
              title: '상대방 차단',
              subtitle: '연결을 끊고 공유 기록을 서로에게 숨겨요',
              isDestructive: true,
              enabled: canAct,
              onTap: onBlockPartnerPressed,
            ),
          ],
        ),
        SettingsGroup(
          label: '연결 관리',
          children: [
            SettingsActionRow(
              key: Key('couple-settings-disconnect-action'),
              icon: SettingsIcons.disconnect,
              title: '커플 연결 해제',
              subtitle: '연결 해제 후에도 기록은 30일 동안 보관돼요',
              isDestructive: true,
              isLoading: isProcessing,
              enabled: canAct,
              onTap: onDisconnectPressed,
            ),
          ],
        ),
      ],
    );
  }
}

class _ArchivedCoupleSettingsContent extends StatelessWidget {
  const _ArchivedCoupleSettingsContent({
    required this.couple,
    required this.isProcessing,
    required this.onReconnectPressed,
    required this.onDeletePressed,
  });

  final Couple couple;
  final bool isProcessing;
  final VoidCallback onReconnectPressed;
  final VoidCallback onDeletePressed;

  @override
  Widget build(BuildContext context) {
    final expiresAt = couple.archiveExpiresAt;

    return SettingsDetailList(
      children: [
        SettingsGroup(
          label: '보관 상태',
          children: [
            SettingsStatusRow(
              icon: SettingsIcons.archive,
              title: '기록을 보관 중이에요',
              subtitle: expiresAt == null
                  ? '보관 만료일을 불러오지 못했어요'
                  : '${_formatDate(expiresAt)}까지 읽기 전용으로 보관돼요',
            ),
          ],
        ),
        SettingsGroup(
          label: '연결 관리',
          dividerIndent: SettingsGroup.iconDividerIndent,
          children: [
            SettingsActionRow(
              key: const Key('couple-settings-reconnect-action'),
              icon: SettingsIcons.reconnect,
              title: '다시 연결하기',
              subtitle: '기존 기록을 이어서 사용할 수 있어요',
              enabled: !isProcessing,
              onTap: onReconnectPressed,
            ),
            SettingsActionRow(
              key: const Key('couple-settings-delete-action'),
              icon: SettingsIcons.delete,
              title: '보관 데이터 즉시 삭제',
              subtitle: '삭제한 기록은 다시 복구할 수 없어요',
              isDestructive: true,
              isLoading: isProcessing,
              enabled: !isProcessing,
              onTap: onDeletePressed,
            ),
          ],
        ),
      ],
    );
  }
}

String _formatDate(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year.$month.$day';
}

String _questionTimeSubtitle(
  QuestionDeliveryTime effectiveTime,
  QuestionDeliveryTime? pendingTime,
  DateTime? pendingEffectiveDate,
) {
  if (pendingTime == null || pendingEffectiveDate == null) {
    return effectiveTime.label;
  }
  return '${pendingTime.label} · ${_formatDate(pendingEffectiveDate)}부터';
}

String? _partnerUserId({
  required Couple couple,
  required String? currentUserId,
}) {
  if (currentUserId == null || !couple.isActive) {
    return null;
  }
  if (couple.userAId == currentUserId) {
    return couple.userBId;
  }
  if (couple.userBId == currentUserId) {
    return couple.userAId;
  }
  return null;
}
