import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../couple/application/couple_controller.dart';
import '../../../couple/data/couple.dart';
import '../../application/couple_recording_overview_controller.dart';
import '../../application/recording_attention_controller.dart';
import '../../application/home_recording_drag_session.dart';
import '../../application/home_recording_placement_geometry.dart';
import '../../application/home_recording_placement_state.dart';
import '../../application/recording_playback_controller.dart';
import '../../application/recording_slot_placement_session.dart';
import '../../data/couple_recording.dart';
import '../../data/couple_recording_failure.dart';
import 'home_recording_artwork_item.dart';
import 'home_recording_artwork_trash_target.dart';

class HomeRecordingArtworkLayer extends ConsumerStatefulWidget {
  const HomeRecordingArtworkLayer({super.key});

  @override
  ConsumerState<HomeRecordingArtworkLayer> createState() =>
      _HomeRecordingArtworkLayerState();
}

class _HomeRecordingArtworkLayerState
    extends ConsumerState<HomeRecordingArtworkLayer> {
  final Map<String, int> _pulseTokens = {};
  final Set<String> _busySlotIds = {};
  HomeRecordingDragSession _dragSession = const HomeRecordingDragSession.idle();
  HomeRecordingPlacementState _placementState =
      HomeRecordingPlacementState.initial();

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(coupleRecordingOverviewControllerProvider);
    final coupleAsync = ref.watch(coupleControllerProvider);
    final placementSessionSlotId = ref.watch(
      recordingSlotPlacementSessionProvider,
    );
    final playbackState = ref.watch(
      recordingPlaybackControllerProvider(RecordingPlaybackSurface.home),
    );
    final overview = switch (overviewAsync) {
      AsyncData<CoupleRecordingOverview?>(:final value) => value,
      _ => null,
    };
    final canEdit = switch (coupleAsync) {
      AsyncData<Couple?>(:final value) => value?.canEditSharedData ?? false,
      _ => false,
    };
    if (overview == null) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = constraints.biggest;
        if (canvasSize.isEmpty || !canvasSize.isFinite) {
          return const SizedBox.shrink();
        }

        final itemSize = _itemSizeFor(canvasSize.width);
        final geometry = HomeRecordingPlacementGeometry(
          canvasSize: canvasSize,
          itemSize: itemSize,
          forbiddenRects: const [],
        );
        _placementState = _placementState.synchronize(overview);

        final slotsById = {
          for (final slot in overview.savedSlots) slot.slotId: slot,
        };
        _schedulePlacementSession(
          slotId: placementSessionSlotId,
          slot: placementSessionSlotId == null
              ? null
              : slotsById[placementSessionSlotId],
          geometry: geometry,
          overview: overview,
          canEdit: canEdit,
        );

        final displayedSlots = _bringFront(
          _placementState.displayedSlots(overview),
        );
        final trashRect = _trashRect(canvasSize);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final slot in displayedSlots)
              if (!_placementState.isHidden(slot.slotId))
                if (_positionFor(slot, geometry) case final position?)
                  Positioned(
                    key: ValueKey(
                      'home-recording-artwork-positioned-${slot.slotId}',
                    ),
                    left: position.dx - itemSize / 2,
                    top: position.dy - itemSize / 2,
                    width: itemSize,
                    height: itemSize,
                    child: HomeRecordingArtworkItem(
                      slot: slot,
                      size: itemSize,
                      isBusy: _busySlotIds.contains(slot.slotId),
                      isDragging: _dragSession.draggingSlotId == slot.slotId,
                      pulseToken: _pulseTokens[slot.slotId],
                      isPlaying:
                          playbackState.isPlaying &&
                          playbackState.activeTargetKey ==
                              RecordingPlaybackTarget.homeSlot(slot).key,
                      showAttentionIndicator: slot.isUnseen,
                      onTap: () => _togglePlayback(slot),
                      onLongPress: canEdit
                          ? () => _replaceSlotRecording(slot, overview)
                          : null,
                      onPanStart: canEdit
                          ? (_) => _startDrag(slot, position)
                          : null,
                      onPanUpdate: canEdit
                          ? (details) => _updateDrag(
                              slot: slot,
                              delta: details.delta,
                              canvasSize: canvasSize,
                              itemSize: itemSize,
                              trashRect: trashRect,
                            )
                          : null,
                      onPanEnd: canEdit
                          ? (_) => _finishDrag(slot, geometry)
                          : null,
                      onPanCancel: canEdit ? _cancelDrag : null,
                    ),
                  ),
            if (_dragSession.draggingSlotId != null)
              Positioned.fromRect(
                rect: trashRect,
                child: HomeRecordingArtworkTrashTarget(
                  isActive: _dragSession.isOverTrash,
                ),
              ),
          ],
        );
      },
    );
  }

  double _itemSizeFor(double canvasWidth) {
    final minimumSize = canvasWidth < 72 ? canvasWidth : 72.0;
    final maximumSize = canvasWidth < 104 ? canvasWidth : 104.0;
    return (canvasWidth * 0.24).clamp(minimumSize, maximumSize);
  }

  List<CoupleRecordingSlot> _bringFront(List<CoupleRecordingSlot> slots) {
    final frontSlotId = _dragSession.frontSlotId;
    if (frontSlotId == null) {
      return slots;
    }
    final index = slots.indexWhere((slot) => slot.slotId == frontSlotId);
    if (index < 0 || index == slots.length - 1) {
      return slots;
    }
    return List.unmodifiable([
      for (var slotIndex = 0; slotIndex < slots.length; slotIndex++)
        if (slotIndex != index) slots[slotIndex],
      slots[index],
    ]);
  }

  Offset? _positionFor(
    CoupleRecordingSlot slot,
    HomeRecordingPlacementGeometry geometry,
  ) {
    if (_dragSession.draggingSlotId == slot.slotId) {
      return _dragSession.dragPosition;
    }
    return _placementState.positionFor(slot, geometry);
  }

  void _schedulePlacementSession({
    required String? slotId,
    required CoupleRecordingSlot? slot,
    required HomeRecordingPlacementGeometry geometry,
    required CoupleRecordingOverview overview,
    required bool canEdit,
  }) {
    if (slotId == null || _placementState.isPlacementSessionRunning) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _placementState.isPlacementSessionRunning) {
        return;
      }
      if (!canEdit) {
        ref.read(recordingSlotPlacementSessionProvider.notifier).clear();
        return;
      }
      if (slot == null || slot.artwork == null) {
        ref.read(recordingSlotPlacementSessionProvider.notifier).clear();
        _showMessage('배치할 슬롯 그림을 찾지 못했어요.');
        return;
      }
      if (slot.placement != null) {
        ref.read(recordingSlotPlacementSessionProvider.notifier).consume();
        _pulse(slot.slotId);
        return;
      }

      unawaited(_placeNewSlot(slot, overview, geometry));
    });
  }

  Future<void> _placeNewSlot(
    CoupleRecordingSlot slot,
    CoupleRecordingOverview overview,
    HomeRecordingPlacementGeometry geometry,
  ) async {
    _placementState = _placementState.startSession();
    ref.read(recordingSlotPlacementSessionProvider.notifier).consume();
    final occupied = overview.placedSlots
        .map((placedSlot) => _positionFor(placedSlot, geometry))
        .whereType<Offset>();
    final defaultPosition = geometry.findDefaultPosition(occupied: occupied);
    if (defaultPosition == null) {
      _placementState = _placementState.endSession();
      _showMessage('이 화면 크기에서는 그림을 둘 공간이 부족해요.');
      return;
    }

    setState(() {
      _placementState = _placementState.beginNewPlacement(
        slotId: slot.slotId,
        position: defaultPosition,
      );
      _busySlotIds.add(slot.slotId);
    });

    try {
      final normalized = geometry.normalize(defaultPosition);
      await ref
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .upsertSlotPlacement(
            slotId: slot.slotId,
            normalizedX: normalized.dx,
            normalizedY: normalized.dy,
            expectedPlacementRevision: null,
          );
      if (mounted) {
        _pulse(slot.slotId);
      }
    } catch (error) {
      _showMessage(_messageForError(error));
    } finally {
      _placementState = _placementState.endSession();
      if (mounted) {
        setState(() {
          _placementState = _placementState.completeNewPlacement(slot.slotId);
          _busySlotIds.remove(slot.slotId);
        });
      }
    }
  }

  void _startDrag(CoupleRecordingSlot slot, Offset position) {
    if (_busySlotIds.contains(slot.slotId) || slot.placement == null) {
      return;
    }
    setState(() {
      _dragSession = _dragSession.start(
        slotId: slot.slotId,
        position: position,
      );
    });
  }

  void _updateDrag({
    required CoupleRecordingSlot slot,
    required Offset delta,
    required Size canvasSize,
    required double itemSize,
    required Rect trashRect,
  }) {
    final updatedSession = _dragSession.update(
      slotId: slot.slotId,
      delta: delta,
      canvasSize: canvasSize,
      itemSize: itemSize,
      trashRect: trashRect,
    );
    if (identical(updatedSession, _dragSession)) {
      return;
    }
    setState(() {
      _dragSession = updatedSession;
    });
  }

  void _finishDrag(
    CoupleRecordingSlot slot,
    HomeRecordingPlacementGeometry geometry,
  ) {
    if (_dragSession.draggingSlotId != slot.slotId) {
      return;
    }
    final dragPosition = _dragSession.dragPosition;
    final shouldDelete = _dragSession.isOverTrash;
    setState(() {
      _dragSession = _dragSession.end(slotId: slot.slotId);
    });

    if (shouldDelete) {
      unawaited(_deletePlacement(slot));
      return;
    }
    if (dragPosition == null) {
      setState(() {
        _dragSession = _dragSession.clearFront();
      });
      return;
    }
    final resolved = geometry.resolve(dragPosition);
    if (resolved == null) {
      setState(() {
        _dragSession = _dragSession.clearFront();
      });
      _showMessage('그림을 둘 수 있는 위치에 놓아 주세요.');
      return;
    }
    unawaited(_persistPosition(slot, resolved, geometry));
  }

  void _cancelDrag() {
    if (_dragSession.draggingSlotId == null) {
      return;
    }
    setState(() {
      _dragSession = _dragSession.cancel();
    });
  }

  Future<void> _persistPosition(
    CoupleRecordingSlot slot,
    Offset position,
    HomeRecordingPlacementGeometry geometry,
  ) async {
    final placement = slot.placement;
    if (placement == null) {
      return;
    }

    setState(() {
      _placementState = _placementState.beginMove(
        slotId: slot.slotId,
        position: position,
        baseRevision: placement.revision,
      );
      _busySlotIds.add(slot.slotId);
    });
    try {
      final normalized = geometry.normalize(position);
      await ref
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .upsertSlotPlacement(
            slotId: slot.slotId,
            normalizedX: normalized.dx,
            normalizedY: normalized.dy,
            expectedPlacementRevision: placement.revision,
          );
    } catch (error) {
      _showMessage(_messageForError(error));
    } finally {
      if (mounted) {
        setState(() {
          _dragSession = _dragSession.clearFront();
          _placementState = _placementState.completeMove(slot.slotId);
          _busySlotIds.remove(slot.slotId);
        });
      }
    }
  }

  Future<void> _deletePlacement(CoupleRecordingSlot slot) async {
    final placement = slot.placement;
    if (placement == null) {
      return;
    }

    setState(() {
      if (_dragSession.frontSlotId == slot.slotId) {
        _dragSession = _dragSession.clearFront();
      }
      _placementState = _placementState.beginDelete(slot.slotId);
      _busySlotIds.add(slot.slotId);
    });
    unawaited(HapticFeedback.mediumImpact());
    try {
      await ref
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .deleteSlotPlacement(
            slotId: slot.slotId,
            expectedPlacementRevision: placement.revision,
          );
    } catch (error) {
      _showMessage(_messageForError(error));
    } finally {
      if (mounted) {
        setState(() {
          _placementState = _placementState.completeDelete(slot.slotId);
          _busySlotIds.remove(slot.slotId);
        });
      }
    }
  }

  Future<void> _replaceSlotRecording(
    CoupleRecordingSlot slot,
    CoupleRecordingOverview overview,
  ) async {
    if (_busySlotIds.contains(slot.slotId)) {
      return;
    }
    final currentRecording = overview.currentRecording;
    if (currentRecording == null) {
      _showMessage('먼저 캐릭터를 길게 눌러 현재 녹음을 남겨 주세요.');
      return;
    }
    if (currentRecording.recordingId == slot.recordingId) {
      _showMessage('이미 현재 녹음이 담긴 슬롯이에요.');
      return;
    }

    setState(() {
      _busySlotIds.add(slot.slotId);
    });
    unawaited(HapticFeedback.mediumImpact());
    try {
      try {
        await ref
            .read(
              recordingPlaybackControllerProvider(RecordingPlaybackSurface.home)
                  .notifier,
            )
            .reset();
      } catch (_) {}
      await ref
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .saveCurrentRecordingToSlot(
            slotIndex: slot.slotIndex,
            title: slot.title,
            expectedSlotRevision: slot.slotRevision,
          );
      _showMessage('현재 녹음으로 교체했어요.');
    } catch (error) {
      _showMessage(_messageForError(error));
    } finally {
      if (mounted) {
        setState(() {
          _busySlotIds.remove(slot.slotId);
        });
      }
    }
  }

  Future<void> _togglePlayback(CoupleRecordingSlot slot) async {
    if (_busySlotIds.contains(slot.slotId)) {
      return;
    }
    try {
      final action = await ref
          .read(
            recordingPlaybackControllerProvider(RecordingPlaybackSurface.home)
                .notifier,
          )
          .toggle(RecordingPlaybackTarget.homeSlot(slot));
      if (action == RecordingPlaybackAction.started) {
        await ref
            .read(recordingAttentionControllerProvider)
            .acknowledgeSlotRecording(slot);
      }
    } catch (_) {
      _showMessage('녹음을 재생하지 못했어요.');
    }
  }

  void _pulse(String slotId) {
    if (!mounted) {
      return;
    }
    setState(() {
      _pulseTokens[slotId] = (_pulseTokens[slotId] ?? 0) + 1;
      _dragSession = _dragSession.bringToFront(slotId);
    });
  }

  Rect _trashRect(Size canvasSize) {
    return Rect.fromCenter(
      center: Offset(canvasSize.width / 2, canvasSize.height - 42),
      width: 64,
      height: 64,
    );
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _messageForError(Object error) {
    if (error is CoupleRecordingRepositoryException) {
      return switch (error.reason) {
        CoupleRecordingFailureReason.recordingPlacementConflict ||
        CoupleRecordingFailureReason.recordingSlotConflict =>
          '다른 기기에서 변경됐어요. 다시 시도해 주세요.',
        CoupleRecordingFailureReason.recordingPlacementLimitReached =>
          '홈에는 슬롯 그림을 최대 4개까지 둘 수 있어요.',
        CoupleRecordingFailureReason.recordingArtworkRequired =>
          '먼저 슬롯 그림을 만들어 주세요.',
        CoupleRecordingFailureReason.currentRecordingRequired =>
          '먼저 현재 녹음을 남겨 주세요.',
        CoupleRecordingFailureReason.requestTimeout =>
          '요청 시간이 초과됐어요. 다시 시도해 주세요.',
        _ => '슬롯 그림을 업데이트하지 못했어요.',
      };
    }
    return '슬롯 그림을 업데이트하지 못했어요.';
  }
}
