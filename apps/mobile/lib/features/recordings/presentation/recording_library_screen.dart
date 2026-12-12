import 'package:vinscent/core/presentation/widgets/app_glass_alert_dialog.dart';

import 'dart:async';

import '../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../core/presentation/layout/app_landscape_list_detail.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/presentation/widgets/app_sized_network_image.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/presentation/widgets/app_attention_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_input_style.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../couple/application/couple_controller.dart';
import '../../couple/data/couple.dart';
import '../../profile/application/profile_controller.dart';
import '../../safety/data/safety_report.dart';
import '../../safety/presentation/safety_report_sheet.dart';
import '../../settings/presentation/widgets/settings_group.dart';
import '../../shell/presentation/widgets/shell_floating_dock_scope.dart';
import '../../settings/presentation/widgets/settings_page_layout.dart';
import '../application/couple_recording_overview_controller.dart';
import '../application/recording_attention_controller.dart';
import '../application/recording_playback_controller.dart';
import '../application/recording_slot_placement_session.dart';
import '../recording_debug_log.dart';
import '../data/couple_recording.dart';
import '../data/couple_recording_failure.dart';
import 'widgets/recording_slot_action_sheet.dart';

class RecordingLibraryScreen extends ConsumerStatefulWidget {
  const RecordingLibraryScreen({super.key});

  @override
  ConsumerState<RecordingLibraryScreen> createState() =>
      _RecordingLibraryScreenState();
}

class _RecordingLibraryScreenState
    extends ConsumerState<RecordingLibraryScreen> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<CoupleRecordingOverview?>>(
      coupleRecordingOverviewControllerProvider,
      (_, next) {
        if (next is! AsyncData<CoupleRecordingOverview?>) {
          return;
        }

        final overview = next.value;
        final currentRecording = overview?.currentRecording;
        final slotTargets =
            overview?.savedSlots.map(RecordingPlaybackTarget.librarySlot) ??
            const <RecordingPlaybackTarget>[];
        final availableTargetKeys = <String>{
          if (currentRecording != null)
            RecordingPlaybackTarget.libraryCurrent(currentRecording).key,
          ...slotTargets.map((target) => target.key),
        };

        unawaited(
          ref
              .read(
                recordingPlaybackControllerProvider(
                  RecordingPlaybackSurface.library,
                ).notifier,
              )
              .syncAvailableTargetKeys(availableTargetKeys),
        );
      },
    );

    final coupleAsync = ref.watch(coupleControllerProvider);
    final currentUserId = ref.watch(
      profileControllerProvider.select(
        (state) =>
            state.maybeWhen(data: (profile) => profile?.id, orElse: () => null),
      ),
    );
    final overviewAsync = ref.watch(coupleRecordingOverviewControllerProvider);
    final playbackState = ref.watch(
      recordingPlaybackControllerProvider(RecordingPlaybackSurface.library),
    );
    final playbackController = ref.read(
      recordingPlaybackControllerProvider(RecordingPlaybackSurface.library)
          .notifier,
    );

    return SettingsPageLayout(
      title: '녹음 보관함',
      onBackPressed: () {
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go('/home');
      },
      child: coupleAsync.when(
        loading: () => const Center(child: AppLoadingIndicator(radius: 8)),
        error: (_, _) => const _LibraryMessage(title: '녹음 보관함을 불러오지 못했어요.'),
        data: (couple) => overviewAsync.when(
          loading: () => const Center(child: AppLoadingIndicator(radius: 8)),
          error: (_, _) => _LibraryMessage(
            title: '녹음 정보를 불러오지 못했어요.',
            actionLabel: '다시 시도',
            onAction: () => ref
                .read(coupleRecordingOverviewControllerProvider.notifier)
                .refresh(),
          ),
          data: (overview) => _buildContent(
            context: context,
            couple: couple,
            overview: overview,
            playbackState: playbackState,
            playbackController: playbackController,
            currentUserId: currentUserId,
          ),
        ),
      ),
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required Couple? couple,
    required CoupleRecordingOverview? overview,
    required RecordingPlaybackState playbackState,
    required RecordingPlaybackController playbackController,
    required String? currentUserId,
  }) {
    if (couple == null || overview == null) {
      return const _LibraryMessage(title: '보관함을 확인할 수 없어요.');
    }

    final canEdit = couple.canEditSharedData;
    final currentRecording = overview.currentRecording;
    final currentPlaybackTarget = currentRecording == null
        ? null
        : RecordingPlaybackTarget.libraryCurrent(currentRecording);
    final slotsByIndex = {
      for (final slot in overview.savedSlots) slot.slotIndex: slot,
    };

    final slotTiles = <Widget>[
      for (var index = 1; index <= overview.slotLimit; index++)
        _RecordingSlotTile(
          slotIndex: index,
          slot: slotsByIndex[index],
          currentRecording: currentRecording,
          canEdit: canEdit,
          isPlaying: _isSlotPlaying(
            slot: slotsByIndex[index],
            playbackState: playbackState,
          ),
          currentUserId: currentUserId,
          onPlayPressed: _buildSlotPlayCallback(
            slot: slotsByIndex[index],
            playbackController: playbackController,
          ),
          onSavePressed: !canEdit || currentRecording == null || _isProcessing
              ? null
              : slotsByIndex[index] == null
              ? () => context.push('/home/recordings/create/$index')
              : () => _saveSlot(slotIndex: index, slot: slotsByIndex[index]),
          onDeletePressed:
              !canEdit || slotsByIndex[index] == null || _isProcessing
              ? null
              : () => _deleteSlot(slotsByIndex[index]!),
          onArtworkPressed:
              slotsByIndex[index] == null ||
                  (!canEdit && slotsByIndex[index]!.artwork == null)
              ? null
              : () => context.push(
                  '/home/recordings/${slotsByIndex[index]!.slotId}/artwork',
                ),
          onHomePlacementPressed:
              !canEdit || slotsByIndex[index]?.artwork == null
              ? null
              : () => _startHomePlacement(
                  slot: slotsByIndex[index]!,
                  overview: overview,
                ),
          onReportPressed: couple.isActive
              ? _buildSlotReportCallback(
                  context: context,
                  slot: slotsByIndex[index],
                  currentUserId: currentUserId,
                )
              : null,
        ),
    ];
    final content = ListView(
      key: const ValueKey('recording-library-list'),
      padding: ShellFloatingDockScope.pageInsetsOf(context),
      children: [
        SettingsGroup(
          label: '현재 녹음',
          children: [
            if (currentRecording == null)
              const _LibraryEmptyRow(message: '아직 저장된 현재 녹음이 없어요.')
            else
              _CurrentRecordingPreview(
                recording: currentRecording,
                isMine: currentRecording.senderUserId == currentUserId,
                isPlaying:
                    playbackState.isPlaying &&
                    playbackState.activeTargetKey == currentPlaybackTarget!.key,
                onPlayPressed: () => unawaited(
                  _toggleCurrentRecording(
                    recording: currentRecording,
                    playbackTarget: currentPlaybackTarget!,
                    playbackController: playbackController,
                  ),
                ),
                onReportPressed:
                    couple.isActive &&
                        currentUserId != null &&
                        currentRecording.senderUserId != currentUserId
                    ? () => unawaited(
                        _showRecordingReport(
                          context,
                          currentRecording.recordingId,
                        ),
                      )
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 24),
        _LibrarySectionHeader(
          title: '보관 슬롯 ${overview.slotLimit}/10',
          actionLabel: canEdit && overview.slotLimit < 10 ? '슬롯 추가' : null,
          onAction: canEdit && overview.slotLimit < 10 && !_isProcessing
              ? _openNextSlot
              : null,
        ),
        const SizedBox(height: 8),
        _RecordingSlotCollection(children: slotTiles),
      ],
    );
    return AppLandscapeListDetail(
      footer: _LibrarySectionHeader(
        title: '보관 슬롯 ${overview.slotLimit}/10',
        actionLabel: canEdit && overview.slotLimit < 10 ? '슬롯 추가' : null,
        onAction: canEdit && overview.slotLimit < 10 && !_isProcessing
            ? _openNextSlot
            : null,
      ),
      entries: [
        for (var index = 1; index <= overview.slotLimit; index++)
          AppLandscapeEntry(
            id: 'slot-$index',
            title: slotsByIndex[index]?.title ?? '빈 슬롯 $index',
            leading: slotsByIndex[index] == null
                ? const Icon(Icons.mic_none_rounded)
                : _SlotArtworkThumbnail(slot: slotsByIndex[index]!),
            detail: ListView(
              padding: ShellFloatingDockScope.pageInsetsOf(context),
              children: [
                if (slotsByIndex[index]?.artwork case final artwork?)
                  Center(
                    child: SizedBox.square(
                      dimension: 240,
                      child: AppSizedNetworkImage(
                        url: artwork.previewUrl,
                        logicalSize: const Size.square(240),
                        gaplessPlayback: true,
                        fallbackBuilder: (_) =>
                            const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                slotTiles[index - 1],
              ],
            ),
          ),
      ],
      header: currentRecording == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _CurrentRecordingPreview(
                recording: currentRecording,
                isMine: currentRecording.senderUserId == currentUserId,
                isPlaying:
                    playbackState.isPlaying &&
                    playbackState.activeTargetKey == currentPlaybackTarget!.key,
                onPlayPressed: () => unawaited(
                  _toggleCurrentRecording(
                    recording: currentRecording,
                    playbackTarget: currentPlaybackTarget!,
                    playbackController: playbackController,
                  ),
                ),
                onReportPressed:
                    couple.isActive &&
                        currentUserId != null &&
                        currentRecording.senderUserId != currentUserId
                    ? () => unawaited(
                        _showRecordingReport(
                          context,
                          currentRecording.recordingId,
                        ),
                      )
                    : null,
              ),
            ),
      fallback: content,
    );
  }

  VoidCallback? _buildSlotReportCallback({
    required BuildContext context,
    required CoupleRecordingSlot? slot,
    required String? currentUserId,
  }) {
    if (slot == null || currentUserId == null) {
      return null;
    }

    final latestSlotAuthorId =
        slot.updatedByUserId ?? slot.createdByUserId ?? slot.senderUserId;
    final targetId = latestSlotAuthorId != currentUserId
        ? slot.slotId
        : slot.senderUserId != currentUserId
        ? slot.recordingId
        : null;
    if (targetId == null) {
      return null;
    }

    return () => unawaited(_showRecordingReport(context, targetId));
  }

  Future<void> _showRecordingReport(BuildContext context, String targetId) {
    return showSafetyReportSheet(
      context: context,
      target: SafetyReportTarget(
        type: SafetyReportTargetType.recording,
        id: targetId,
      ),
    );
  }

  bool _isSlotPlaying({
    required CoupleRecordingSlot? slot,
    required RecordingPlaybackState playbackState,
  }) {
    if (slot == null) {
      return false;
    }

    final playbackTarget = RecordingPlaybackTarget.librarySlot(slot);
    return playbackState.isPlaying &&
        playbackState.activeTargetKey == playbackTarget.key;
  }

  VoidCallback? _buildSlotPlayCallback({
    required CoupleRecordingSlot? slot,
    required RecordingPlaybackController playbackController,
  }) {
    if (slot == null) {
      return null;
    }

    final playbackTarget = RecordingPlaybackTarget.librarySlot(slot);
    return () => unawaited(
      _toggleSlotRecording(
        slot: slot,
        playbackTarget: playbackTarget,
        playbackController: playbackController,
      ),
    );
  }

  Future<void> _toggleCurrentRecording({
    required CurrentCoupleRecording recording,
    required RecordingPlaybackTarget playbackTarget,
    required RecordingPlaybackController playbackController,
  }) async {
    final action = await playbackController.toggle(playbackTarget);
    if (action == RecordingPlaybackAction.started) {
      await ref
          .read(recordingAttentionControllerProvider)
          .acknowledgeCurrentRecording(recording);
    }
  }

  Future<void> _toggleSlotRecording({
    required CoupleRecordingSlot slot,
    required RecordingPlaybackTarget playbackTarget,
    required RecordingPlaybackController playbackController,
  }) async {
    final action = await playbackController.toggle(playbackTarget);
    if (action == RecordingPlaybackAction.started) {
      await ref
          .read(recordingAttentionControllerProvider)
          .acknowledgeSlotRecording(slot);
    }
  }

  Future<void> _openNextSlot() async {
    final couple = _readAsyncValue(ref.read(coupleControllerProvider));
    final overview = _readAsyncValue(
      ref.read(coupleRecordingOverviewControllerProvider),
    );
    debugRecordingLog(
      'Open slot button pressed: '
      'coupleId=${couple?.id}, canEdit=${couple?.canEditSharedData}, '
      'accessMode=${couple?.accessMode.name}, currentSlotLimit=${overview?.slotLimit}',
    );

    setState(() {
      _isProcessing = true;
    });

    try {
      await ref
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .openNextSlot();
      if (!mounted) {
        return;
      }

      final updatedOverview = _readAsyncValue(
        ref.read(coupleRecordingOverviewControllerProvider),
      );
      debugRecordingLog(
        'Open slot flow completed in screen: '
        'updatedSlotLimit=${updatedOverview?.slotLimit}, '
        'savedSlotCount=${updatedOverview?.savedSlots.length}',
      );
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('새 슬롯을 열었어요.')));
    } catch (error) {
      debugRecordingLog(
        'Open slot flow failed in screen: '
        'errorType=${error.runtimeType}, error=$error',
      );
      _showError(error);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _saveSlot({
    required int slotIndex,
    required CoupleRecordingSlot? slot,
  }) async {
    final title = await _promptForTitle(initialTitle: slot?.title);
    if (title == null || !mounted) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await ref
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .saveCurrentRecordingToSlot(
            slotIndex: slotIndex,
            title: title,
            expectedSlotRevision: slot?.slotRevision,
          );
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(slot == null ? '슬롯에 녹음을 저장했어요.' : '슬롯 녹음을 교체했어요.'),
        ),
      );
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _deleteSlot(CoupleRecordingSlot slot) async {
    final shouldDelete = await showAppConfirmationDialog(
      context: context,
      title: '슬롯을 비울까요?',
      message: "'${slot.title}' 녹음은 즉시 삭제되고 복구할 수 없어요.",
      confirmLabel: '삭제',
    );

    if (!shouldDelete || !mounted) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await ref
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .deleteSlot(
            slotId: slot.slotId,
            expectedSlotRevision: slot.slotRevision,
          );
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('슬롯 녹음을 삭제했어요.')));
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _startHomePlacement({
    required CoupleRecordingSlot slot,
    required CoupleRecordingOverview overview,
  }) {
    if (slot.placement == null && overview.placedSlots.length >= 4) {
      _showError(
        const CoupleRecordingRepositoryException(
          CoupleRecordingFailureReason.recordingPlacementLimitReached,
        ),
      );
      return;
    }

    unawaited(HapticFeedback.mediumImpact());
    ref.read(recordingSlotPlacementSessionProvider.notifier).begin(slot.slotId);
    context.go('/home');
  }

  Future<String?> _promptForTitle({String? initialTitle}) async {
    final controller = TextEditingController(text: initialTitle ?? '');
    final formKey = GlobalKey<FormState>();

    final result = await showAppGlassDialog<String>(
      context: context,
      builder: (context) {
        return AppGlassAlertDialog(
          title: const Text('슬롯 제목'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              maxLength: 20,
              style: AppInputStyle.textStyle,
              decoration: AppInputStyle.decoration(hintText: '제목을 입력해 주세요.'),
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return '제목을 입력해 주세요.';
                }

                if (trimmed.length > 20) {
                  return '제목은 20자까지 입력할 수 있어요.';
                }

                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('취소'),
            ),
            IconButton(
              key: const ValueKey('recording-library-slot-title-save'),
              tooltip: '저장',
              color: AppColors.brandAction,
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                Navigator.of(context).pop(controller.text.trim());
              },
              icon: const Icon(Icons.check_rounded),
            ),
          ],
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.dispose();
    });
    return result;
  }

  void _showError(Object error) {
    if (!mounted) {
      return;
    }

    debugRecordingLog(
      'Recording library error surfaced to user: '
      'errorType=${error.runtimeType}, error=$error, '
      'message=${_messageForError(error)}',
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(_messageForError(error))));
  }

  T? _readAsyncValue<T>(AsyncValue<T> value) {
    return switch (value) {
      AsyncData<T> data => data.value,
      _ => null,
    };
  }

  String _messageForError(Object error) {
    if (error is CoupleRecordingRepositoryException) {
      return switch (error.reason) {
        CoupleRecordingFailureReason.configMissing =>
          '앱 설정을 불러오지 못했어요. 다시 실행해 주세요.',
        CoupleRecordingFailureReason.authRequired =>
          '로그인 상태를 확인한 뒤 다시 시도해 주세요.',
        CoupleRecordingFailureReason.activeCoupleRequired =>
          '현재 연결된 커플만 보관함을 수정할 수 있어요.',
        CoupleRecordingFailureReason.readableCoupleRequired =>
          '보관함 정보를 불러온 뒤 다시 시도해 주세요.',
        CoupleRecordingFailureReason.recordingSlotConflict =>
          '보관함이 다른 기기에서 변경됐어요. 화면을 새로고침한 뒤 다시 시도해 주세요.',
        CoupleRecordingFailureReason.recordingSlotLocked => '아직 열리지 않은 슬롯이에요.',
        CoupleRecordingFailureReason.recordingSlotLimitReached =>
          '더 이상 열 수 있는 슬롯이 없어요.',
        CoupleRecordingFailureReason.currentRecordingRequired =>
          '먼저 현재 녹음을 남겨 주세요.',
        CoupleRecordingFailureReason.invalidRecordingArtwork =>
          '그림을 저장할 수 있는 크기로 줄여 주세요.',
        CoupleRecordingFailureReason.recordingArtworkFileMissing =>
          '그림 파일 업로드를 완료하지 못했어요.',
        CoupleRecordingFailureReason.recordingArtworkRequired =>
          '먼저 슬롯 그림을 만들어 주세요.',
        CoupleRecordingFailureReason.recordingPlacementConflict =>
          '홈 배치가 다른 기기에서 변경됐어요. 다시 시도해 주세요.',
        CoupleRecordingFailureReason.recordingPlacementLimitReached =>
          '홈에는 슬롯 그림을 최대 4개까지 둘 수 있어요.',
        CoupleRecordingFailureReason.invalidRecordingSlotTitle =>
          '제목은 1자 이상 20자 이하로 입력해 주세요.',
        CoupleRecordingFailureReason.requestTimeout =>
          '요청이 지연되고 있어요. 다시 시도해 주세요.',
        _ => '보관함을 업데이트하지 못했어요.',
      };
    }

    return '보관함을 업데이트하지 못했어요.';
  }
}

class _RecordingSlotCollection extends StatelessWidget {
  const _RecordingSlotCollection({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (!AppPortraitLayout.of(context).isTablet) {
      return SettingsGroup(
        dividerIndent: 84,
        radius: 8,
        dividerThickness: 1,
        children: children,
      );
    }
    return AppPortraitSections(
      spacing: 16,
      children: [
        for (final child in children) SettingsGroup(children: [child]),
      ],
    );
  }
}

class _LibrarySectionHeader extends StatelessWidget {
  const _LibrarySectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;

    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              title,
              style: AppTextStyles.homeCharacterLabel.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
        if (actionLabel != null)
          IconButton(
            key: const Key('recording-library-add-slot'),
            tooltip: actionLabel,
            onPressed: onAction,
            icon: const Icon(Icons.add_rounded),
          ),
      ],
    );
  }
}

class _LibraryEmptyRow extends StatelessWidget {
  const _LibraryEmptyRow({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            message,
            style: AppTextStyles.homeCharacterLabel.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _CurrentRecordingPreview extends StatelessWidget {
  const _CurrentRecordingPreview({
    required this.recording,
    required this.isMine,
    required this.isPlaying,
    required this.onPlayPressed,
    this.onReportPressed,
  });

  final CurrentCoupleRecording recording;
  final bool isMine;
  final bool isPlaying;
  final VoidCallback onPlayPressed;
  final VoidCallback? onReportPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isPlaying ? '현재 녹음 일시정지' : '현재 녹음 재생',
      child: InkWell(
        key: const ValueKey('recording-library-current-row'),
        onTap: onPlayPressed,
        splashColor: AppColors.settingsPressed,
        highlightColor: AppColors.settingsPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                AppAttentionIndicator(
                  key: const Key('recording-library-current-attention'),
                  isVisible: recording.isUnseen,
                  semanticsLabel: '새 현재 녹음 있음',
                  offset: const Offset(1, -1),
                  child: Icon(
                    isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_outline_rounded,
                    color: AppColors.textPrimary,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isMine ? '내가 남긴 녹음' : '상대가 남긴 녹음',
                        style: AppTextStyles.homeBody,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatRecordedAt(recording.recordedAt)} · ${_formatDuration(recording.duration)}',
                        style: AppTextStyles.homeCharacterLabel.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onReportPressed != null)
                  IconButton(
                    key: const Key('recording-library-current-report'),
                    onPressed: onReportPressed,
                    tooltip: '\ub179\uc74c \uc2e0\uace0',
                    icon: const Icon(Icons.flag_outlined, size: 20),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordingSlotTile extends StatelessWidget {
  const _RecordingSlotTile({
    required this.slotIndex,
    required this.slot,
    required this.currentRecording,
    required this.canEdit,
    required this.isPlaying,
    required this.currentUserId,
    this.onPlayPressed,
    this.onSavePressed,
    this.onDeletePressed,
    this.onArtworkPressed,
    this.onHomePlacementPressed,
    this.onReportPressed,
  });

  final int slotIndex;
  final CoupleRecordingSlot? slot;
  final CurrentCoupleRecording? currentRecording;
  final bool canEdit;
  final bool isPlaying;
  final String? currentUserId;
  final VoidCallback? onPlayPressed;
  final VoidCallback? onSavePressed;
  final VoidCallback? onDeletePressed;
  final VoidCallback? onArtworkPressed;
  final VoidCallback? onHomePlacementPressed;
  final VoidCallback? onReportPressed;

  @override
  Widget build(BuildContext context) {
    final slot = this.slot;

    return slot == null
        ? _EmptySlotContent(
            slotIndex: slotIndex,
            canEdit: canEdit,
            hasCurrentRecording: currentRecording != null,
            onSavePressed: onSavePressed,
          )
        : _FilledSlotContent(
            slot: slot,
            canEdit: canEdit,
            isPlaying: isPlaying,
            currentUserId: currentUserId,
            onPlayPressed: onPlayPressed,
            onSavePressed: onSavePressed,
            onDeletePressed: onDeletePressed,
            onArtworkPressed: onArtworkPressed,
            onHomePlacementPressed: onHomePlacementPressed,
            onReportPressed: onReportPressed,
          );
  }
}

class _EmptySlotContent extends StatelessWidget {
  const _EmptySlotContent({
    required this.slotIndex,
    required this.canEdit,
    required this.hasCurrentRecording,
    this.onSavePressed,
  });

  final int slotIndex;
  final bool canEdit;
  final bool hasCurrentRecording;
  final VoidCallback? onSavePressed;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: AppPortraitLayout.of(context).isTablet ? 112 : 76,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox.square(
              dimension: AppPortraitLayout.of(context).isTablet ? 84 : 56,
              child: const Icon(
                Icons.mic_none_rounded,
                color: AppColors.textMuted,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('슬롯 $slotIndex', style: AppTextStyles.homeBody),
                  const SizedBox(height: 4),
                  Text(
                    hasCurrentRecording ? '비어 있음' : '저장할 현재 녹음이 없어요.',
                    style: AppTextStyles.homeCharacterLabel.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (canEdit)
              IconButton(
                key: ValueKey('recording-library-empty-slot-save-$slotIndex'),
                tooltip: '현재 녹음 저장',
                color: AppColors.brandAction,
                onPressed: hasCurrentRecording ? onSavePressed : null,
                icon: const Icon(Icons.check_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class _SlotArtworkThumbnail extends StatelessWidget {
  const _SlotArtworkThumbnail({required this.slot});

  final CoupleRecordingSlot slot;

  @override
  Widget build(BuildContext context) {
    final artwork = slot.artwork;
    final extent = AppPortraitLayout.of(context).isTablet ? 84.0 : 56.0;

    return SizedBox.square(
      key: artwork == null
          ? null
          : ValueKey('recording-slot-artwork-${slot.slotId}'),
      dimension: extent,
      child: artwork == null
          ? const Icon(
              Icons.mic_none_rounded,
              color: AppColors.textMuted,
              size: 28,
            )
          : AppSizedNetworkImage(
              url: artwork.previewUrl,
              logicalSize: Size.square(extent),
              gaplessPlayback: true,
              fallbackBuilder: (context) => const Icon(
                Icons.broken_image_outlined,
                color: AppColors.textMuted,
              ),
            ),
    );
  }
}

class _FilledSlotContent extends StatelessWidget {
  const _FilledSlotContent({
    required this.slot,
    required this.canEdit,
    required this.isPlaying,
    required this.currentUserId,
    this.onPlayPressed,
    this.onSavePressed,
    this.onDeletePressed,
    this.onArtworkPressed,
    this.onHomePlacementPressed,
    this.onReportPressed,
  });

  final CoupleRecordingSlot slot;
  final bool canEdit;
  final bool isPlaying;
  final String? currentUserId;
  final VoidCallback? onPlayPressed;
  final VoidCallback? onSavePressed;
  final VoidCallback? onDeletePressed;
  final VoidCallback? onArtworkPressed;
  final VoidCallback? onHomePlacementPressed;
  final VoidCallback? onReportPressed;

  @override
  Widget build(BuildContext context) {
    final isMine = slot.senderUserId == currentUserId;
    final hasMenu =
        onArtworkPressed != null ||
        onHomePlacementPressed != null ||
        onSavePressed != null ||
        onDeletePressed != null ||
        onReportPressed != null;

    return Semantics(
      button: true,
      label: isPlaying ? '${slot.title} 일시정지' : '${slot.title} 재생',
      child: InkWell(
        key: ValueKey('recording-library-slot-${slot.slotId}'),
        onTap: onPlayPressed,
        onLongPress: onHomePlacementPressed,
        splashColor: AppColors.settingsPressed,
        highlightColor: AppColors.settingsPressed,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: AppPortraitLayout.of(context).isTablet ? 112 : 76,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                AppAttentionIndicator(
                  key: ValueKey(
                    'recording-library-slot-attention-${slot.slotId}',
                  ),
                  isVisible: slot.isUnseen,
                  semanticsLabel: '새 슬롯 녹음 있음',
                  offset: const Offset(1, -1),
                  child: _SlotArtworkThumbnail(slot: slot),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(slot.title, style: AppTextStyles.homeBodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        '${isMine ? '내가 남김' : '상대가 남김'} · ${_formatRecordedAt(slot.recordedAt)} · ${_formatDuration(slot.duration)}',
                        style: AppTextStyles.homeCharacterLabel.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: AppColors.textMuted,
                  size: 22,
                ),
                if (hasMenu)
                  IconButton(
                    key: ValueKey('recording-library-slot-menu-${slot.slotId}'),
                    tooltip: '더보기',
                    onPressed: () => _openActionSheet(context),
                    icon: const Icon(Icons.more_horiz),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openActionSheet(BuildContext context) async {
    final action = await showRecordingSlotActionSheet(
      context: context,
      slotId: slot.slotId,
      artworkAction: onArtworkPressed == null
          ? null
          : slot.artwork == null
          ? RecordingSlotArtworkAction.add
          : canEdit
          ? RecordingSlotArtworkAction.edit
          : RecordingSlotArtworkAction.view,
      showHomePlacement: onHomePlacementPressed != null,
      showReplace: onSavePressed != null,
      showReport: onReportPressed != null,
      showDelete: onDeletePressed != null,
    );
    if (!context.mounted || action == null) {
      return;
    }

    switch (action) {
      case RecordingSlotAction.artwork:
        onArtworkPressed?.call();
      case RecordingSlotAction.homePlacement:
        onHomePlacementPressed?.call();
      case RecordingSlotAction.replace:
        onSavePressed?.call();
      case RecordingSlotAction.report:
        onReportPressed?.call();
      case RecordingSlotAction.delete:
        onDeletePressed?.call();
    }
  }
}

class _LibraryMessage extends StatelessWidget {
  const _LibraryMessage({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: AppTextStyles.homeBodyMedium),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ],
      ),
    );
  }
}

String _formatRecordedAt(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.month}/${value.day} $hour:$minute';
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
