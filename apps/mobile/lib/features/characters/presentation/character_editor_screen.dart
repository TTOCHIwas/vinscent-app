import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/drawing/app_drawing.dart';
import '../../../core/drawing/app_drawing_controller.dart';
import '../../../core/drawing/app_drawing_painter.dart';
import '../../../core/drawing/widgets/app_drawing_canvas.dart';
import '../../../core/drawing/widgets/app_canvas_color_picker.dart';
import '../../../core/drawing/widgets/app_drawing_canvas_layout.dart';
import '../../../core/drawing/widgets/app_drawing_style_controls.dart';
import '../../../core/drawing/widgets/app_drawing_toolbar.dart';
import '../../../core/presentation/widgets/app_page_header.dart';
import '../../../core/presentation/widgets/app_confirmation_dialog.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../account/presentation/setup_account_button.dart';
import '../../couple/application/couple_controller.dart';
import '../../couple/data/couple_failure.dart';
import '../../profile/application/profile_controller.dart';
import '../../safety/data/safety_report.dart';
import '../../safety/presentation/safety_report_sheet.dart';
import '../application/couple_character_controller.dart';
import '../data/couple_character_failure.dart';

class CharacterEditorScreen extends ConsumerStatefulWidget {
  const CharacterEditorScreen({super.key}) : isInitialSetup = false;

  const CharacterEditorScreen.initialSetup({super.key}) : isInitialSetup = true;

  final bool isInitialSetup;

  @override
  ConsumerState<CharacterEditorScreen> createState() =>
      _CharacterEditorScreenState();
}

class _CharacterEditorScreenState extends ConsumerState<CharacterEditorScreen> {
  static const _exportSize = 512;

  late final AppDrawingController _drawingController;
  final _colorSamplingKey = GlobalKey();
  String _originalDrawingJson = AppDrawingData.empty().toJsonString();
  bool _isLoadingDrawing = true;
  bool _loadFailed = false;
  bool _isSaving = false;

  bool get _isReadOnly {
    final couple = ref
        .read(coupleControllerProvider)
        .maybeWhen(data: (value) => value, orElse: () => null);
    if (couple == null || !couple.canEditSharedData) {
      return true;
    }
    if (!widget.isInitialSetup) {
      return false;
    }

    final profileId = ref
        .read(profileControllerProvider)
        .maybeWhen(data: (profile) => profile?.id, orElse: () => null);
    return profileId == null ||
        !couple.isInitialSetupOwner(profileId) ||
        !couple.isCharacterSetupPending ||
        !couple.hasRelationshipStartDate;
  }

  bool get _canSave {
    return !_isReadOnly &&
        !_isLoadingDrawing &&
        !_loadFailed &&
        !_isSaving &&
        _drawingController.hasVisibleContent;
  }

  bool get _canClear {
    return !_isReadOnly &&
        !_isLoadingDrawing &&
        !_loadFailed &&
        !_isSaving &&
        _drawingController.canClear;
  }

  bool get _canUndo {
    return !_isReadOnly &&
        !_isLoadingDrawing &&
        !_loadFailed &&
        !_isSaving &&
        _drawingController.canUndo;
  }

  bool get _canSkip =>
      widget.isInitialSetup &&
      !_isReadOnly &&
      !_isLoadingDrawing &&
      !_loadFailed &&
      !_isSaving;

  bool get _isDrawingReadOnly =>
      _isReadOnly || _isLoadingDrawing || _loadFailed || _isSaving;

  bool get _hasUnsavedChanges =>
      !_isLoadingDrawing &&
      !_loadFailed &&
      _drawingController.drawingData.toJsonString() != _originalDrawingJson;

  @override
  void initState() {
    super.initState();
    _drawingController = AppDrawingController()
      ..addListener(_handleDrawingChanged);
    if (widget.isInitialSetup) {
      _isLoadingDrawing = false;
    } else {
      Future<void>.microtask(_loadExistingDrawing);
    }
  }

  @override
  void dispose() {
    _drawingController
      ..removeListener(_handleDrawingChanged)
      ..dispose();
    super.dispose();
  }

  void _handleDrawingChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadExistingDrawing() async {
    if (mounted) {
      setState(() {
        _isLoadingDrawing = true;
        _loadFailed = false;
      });
    }

    try {
      final character = await ref.read(
        coupleCharacterControllerProvider.future,
      );
      if (!mounted) {
        return;
      }

      if (character == null) {
        _originalDrawingJson = AppDrawingData.empty().toJsonString();
        return;
      }

      final drawingDataJson = await ref
          .read(coupleCharacterControllerProvider.notifier)
          .fetchDrawingData(character);
      if (!mounted) {
        return;
      }
      if (drawingDataJson == null) {
        throw StateError('Character drawing data is missing.');
      }

      final drawingData = AppDrawingData.fromJsonString(drawingDataJson);
      _originalDrawingJson = drawingData.toJsonString();
      _drawingController.replaceStrokes(drawingData.strokes);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadFailed = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDrawing = false;
        });
      }
    }
  }

  Future<void> _retryLoadExistingDrawing() async {
    ref.invalidate(coupleCharacterControllerProvider);
    await _loadExistingDrawing();
  }

  void _startStroke(AppDrawingPoint point) {
    if (_isDrawingReadOnly) {
      return;
    }

    _drawingController.startStroke(point);
  }

  void _updateStroke(AppDrawingPoint point) {
    if (_isDrawingReadOnly) {
      return;
    }

    _drawingController.updateStroke(point);
  }

  void _endStroke() {
    if (_isDrawingReadOnly) {
      return;
    }

    _drawingController.endStroke();
  }

  void _undoLastStroke() {
    if (!_canUndo) {
      return;
    }

    _drawingController.undo();
  }

  Future<void> _confirmClearCanvas() async {
    if (!_canClear) {
      return;
    }

    final shouldClear = await showAppConfirmationDialog(
      context: context,
      title: '그림을 모두 지울까요?',
      message: '저장하기 전까지는 현재 화면에서만 지워져요.',
      confirmLabel: '삭제',
    );

    if (!mounted || !shouldClear) {
      return;
    }

    _drawingController.clear();
  }

  Future<void> _save() async {
    if (!_canSave) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final drawingData = _drawingController.drawingData;
      final imageBytes = await _renderPng(drawingData);

      await ref
          .read(coupleCharacterControllerProvider.notifier)
          .saveCharacter(
            imageBytes: imageBytes,
            drawingDataJson: drawingData.toJsonString(),
          );

      if (mounted) {
        _closeAfterCompletion();
      }
    } catch (error) {
      if (mounted) {
        _showSnackBar(_saveFailureMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _useDefaultCharacter() async {
    if (!_canSkip) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await ref.read(coupleControllerProvider.notifier).useDefaultCharacter();
      if (mounted) {
        _closeAfterCompletion();
      }
    } catch (error) {
      if (mounted) {
        _showSnackBar(_defaultCharacterFailureMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _reportCharacter(String coupleId) {
    return showSafetyReportSheet(
      context: context,
      target: SafetyReportTarget(
        type: SafetyReportTargetType.character,
        id: coupleId,
      ),
    );
  }

  Future<Uint8List> _renderPng(AppDrawingData drawingData) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final size = Size.square(_exportSize.toDouble());

    AppDrawingPainter(strokes: drawingData.strokes).paint(canvas, size);

    final picture = recorder.endRecording();
    final image = await picture.toImage(_exportSize, _exportSize);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    picture.dispose();
    image.dispose();

    if (byteData == null) {
      throw StateError('Character image export failed.');
    }

    return byteData.buffer.asUint8List();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _requestClose() async {
    if (_isSaving) {
      return;
    }

    if (_hasUnsavedChanges) {
      final shouldDiscard = await showAppConfirmationDialog(
        context: context,
        title: '그림을 저장하지 않고 나갈까요?',
        message: '지금 그린 내용은 저장되지 않아요.',
        confirmLabel: '나가기',
        cancelLabel: '계속 그리기',
      );
      if (!mounted || !shouldDiscard) {
        return;
      }
    }

    _closeWithoutSaving();
  }

  void _closeWithoutSaving() {
    if (context.canPop()) {
      context.pop();
      return;
    }

    context.go(widget.isInitialSetup ? '/home' : '/settings');
  }

  void _closeAfterCompletion() {
    if (widget.isInitialSetup) {
      context.go('/home');
      return;
    }

    _closeWithoutSaving();
  }

  String _defaultCharacterFailureMessage(Object error) {
    if (error is CoupleRepositoryException) {
      return switch (error.reason) {
        CoupleFailureReason.initialSetupOwnerRequired =>
          '초대 코드를 입력한 사용자만 설정할 수 있어요.',
        CoupleFailureReason.relationshipDateRequired => '만난 날짜를 먼저 저장해주세요.',
        _ => '기본 캐릭터를 설정하지 못했어요.',
      };
    }
    return '기본 캐릭터를 설정하지 못했어요.';
  }

  String _saveFailureMessage(Object error) {
    if (error is CoupleCharacterRepositoryException) {
      return switch (error.reason) {
        CoupleCharacterFailureReason.configMissing =>
          'Supabase 설정이 없어 저장할 수 없어요.',
        CoupleCharacterFailureReason.authRequired => '로그인이 필요해요.',
        CoupleCharacterFailureReason.activeCoupleRequired =>
          '커플 연결 상태를 다시 확인해 주세요.',
        CoupleCharacterFailureReason.initialSetupOwnerRequired =>
          '초대 코드를 입력한 사용자만 설정할 수 있어요.',
        CoupleCharacterFailureReason.relationshipDateRequired =>
          '만난 날짜를 먼저 저장해주세요.',
        CoupleCharacterFailureReason.invalidPath => '캐릭터 저장 경로가 올바르지 않아요.',
        CoupleCharacterFailureReason.requestTimeout => '요청 시간이 초과됐어요.',
        CoupleCharacterFailureReason.storage => '캐릭터 파일을 저장하지 못했어요.',
        CoupleCharacterFailureReason.unknown => '캐릭터를 저장하지 못했어요.',
      };
    }

    return '캐릭터를 저장하지 못했어요.';
  }

  @override
  Widget build(BuildContext context) {
    final profileId = ref
        .watch(profileControllerProvider)
        .maybeWhen(data: (profile) => profile?.id, orElse: () => null);
    final couple = ref
        .watch(coupleControllerProvider)
        .maybeWhen(data: (couple) => couple, orElse: () => null);
    final character = ref
        .watch(coupleCharacterControllerProvider)
        .maybeWhen(data: (character) => character, orElse: () => null);
    final isArchivedReadOnly = couple?.isArchivedReadOnly ?? false;
    final reportTargetId =
        !widget.isInitialSetup &&
            couple?.canEditSharedData == true &&
            profileId != null &&
            character != null &&
            character.updatedBy != null &&
            character.updatedBy != profileId
        ? character.coupleId
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          unawaited(_requestClose());
        }
      },
      child: Material(
        color: AppColors.background,
        child: SafeArea(
          top: widget.isInitialSetup,
          child: Column(
            children: [
              AppPageHeader(
                adaptToLandscape: false,
                title: '',
                onBackPressed: widget.isInitialSetup ? null : _requestClose,
                leading: widget.isInitialSetup
                    ? TextButton(
                        onPressed: _canSkip ? _useDefaultCharacter : null,
                        child: const Text('건너뛰기'),
                      )
                    : null,
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (reportTargetId != null)
                      IconButton(
                        key: const ValueKey('character-editor-report'),
                        tooltip: '캐릭터 신고',
                        icon: const Icon(Icons.flag_outlined),
                        onPressed: () => _reportCharacter(reportTargetId),
                      ),
                    IconButton(
                      key: const ValueKey('character-editor-save'),
                      tooltip: '저장',
                      color: AppColors.brandAction,
                      onPressed: _canSave ? _save : null,
                      icon: _isSaving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.brandAction,
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                    ),
                  ],
                ),
              ),
              if (isArchivedReadOnly)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    '보관 중에는 기존 캐릭터를 읽기 전용으로만 볼 수 있어요.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              Expanded(
                child: AppDrawingCanvasLayout(
                  toolbar: AppDrawingToolbar(
                    embedded: true,
                    keyPrefix: 'character-drawing',
                    selectedTool: _drawingController.selectedTool,
                    isReadOnly: _isDrawingReadOnly,
                    canUndo: _canUndo,
                    canClear: _canClear,
                    onToolChanged: _drawingController.selectTool,
                    onUndoPressed: _undoLastStroke,
                    onClearPressed: _confirmClearCanvas,
                  ),
                  canvasRegionKey: const ValueKey(
                    'character-drawing-canvas-region',
                  ),
                  canvas: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ColoredBox(
                      color: AppColors.formSurface,
                      child: _isLoadingDrawing
                          ? const Center(child: AppLoadingIndicator(radius: 8))
                          : _loadFailed
                          ? _CharacterLoadFailure(
                              onRetry: _retryLoadExistingDrawing,
                            )
                          : RepaintBoundary(
                              key: _colorSamplingKey,
                              child: ColoredBox(
                                color: AppColors.formSurface,
                                child: AppDrawingCanvas(
                                  strokes: _drawingController.visibleStrokes,
                                  isReadOnly: _isDrawingReadOnly,
                                  onStrokeStart: _startStroke,
                                  onStrokeUpdate: _updateStroke,
                                  onStrokeEnd: _endStroke,
                                ),
                              ),
                            ),
                    ),
                  ),
                  controlsBuilder: (canvasExtent) => AppDrawingStyleControls(
                    embedded: true,
                    previewClearance: AppDrawingToolbar.height,
                    keyPrefix: 'character-drawing',
                    canvasExtent: canvasExtent,
                    selectedColor: _drawingController.selectedColor,
                    selectedStrokeWidth: _drawingController.selectedStrokeWidth,
                    showColorSelection:
                        _drawingController.selectedTool == AppDrawingTool.pen,
                    onColorChanged: _isDrawingReadOnly
                        ? null
                        : _drawingController.selectColor,
                    onPickColor: _isDrawingReadOnly
                        ? null
                        : () => showAppCanvasColorPicker(
                            context: context,
                            canvasKey: _colorSamplingKey,
                            backgroundColor: AppColors.background,
                            keyPrefix: 'character-drawing',
                            canOpen: () => mounted && !_isDrawingReadOnly,
                          ),
                    onStrokeWidthChanged: _isDrawingReadOnly
                        ? null
                        : _drawingController.selectStrokeWidth,
                  ),
                ),
              ),
              if (widget.isInitialSetup)
                SetupAccountButton(enabled: !_isSaving, connected: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _CharacterLoadFailure extends StatelessWidget {
  const _CharacterLoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '캐릭터를 불러오지 못했어요.',
              textAlign: TextAlign.center,
              style: AppTextStyles.homeBodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '기존 그림을 보호하기 위해 편집을 잠시 멈췄어요.',
              textAlign: TextAlign.center,
              style: AppTextStyles.homeCharacterLabel.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('다시 시도')),
          ],
        ),
      ),
    );
  }
}
