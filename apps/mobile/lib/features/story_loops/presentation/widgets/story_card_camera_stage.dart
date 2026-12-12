import 'dart:math' as math;
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/presentation/layout/app_landscape_layout.dart';

import '../../../../core/presentation/widgets/app_glass_icon_button.dart';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../application/story_card_camera_selection.dart';
import '../../application/story_card_camera_framing.dart';
import '../../application/story_card_face_detector.dart';
import '../../application/story_card_face_detector_factory.dart';
import '../../application/story_card_face_effect.dart';
import '../../application/story_card_face_effect_capture.dart';
import '../../data/story_card_camera_effect.dart';
import '../../data/story_card_camera_preference_store.dart';
import '../../data/story_card_film_look.dart';
import '../../data/story_card_type.dart';
import '../../story_loop_debug_log.dart';
import 'story_card_camera_character_overlay.dart';
import 'story_card_camera_controller.dart';
import 'story_card_camera_face_tracker.dart';
import 'story_card_camera_focus_overlay.dart';
import 'story_card_camera_grid.dart';
import 'story_card_camera_layout.dart';
import 'story_card_camera_policy.dart';
import 'story_card_camera_style_selector.dart';
import 'story_card_film_filtered_preview.dart';
import 'story_card_picker_surface.dart';
import 'story_card_type_picker.dart';
import 'story_card_type_icon.dart';

class StoryCardCameraStage extends StatefulWidget {
  const StoryCardCameraStage({
    super.key,
    required this.onBack,
    required this.onImageSelected,
    required this.onTextSelected,
    required this.onDrawingSelected,
    this.initialFilm = const StoryCardFilmState.original(),
    this.onFilmChanged,
    this.initialCardType = StoryCardType.fullBleed,
    this.onCardTypeChanged,
    this.faceDetector,
    this.loadCharacterImage,
    this.showEditorTools = true,
    this.showGalleryButton = true,
    this.guideAspectRatio,
    this.draftCount = 0,
    this.onDraftsPressed,
    this.preferenceStore,
    this.photoIndex = 0,
    this.layoutVersion = storyCardCurrentLayoutVersion,
  });

  final VoidCallback onBack;
  final FutureOr<void> Function(StoryCardCameraSelection) onImageSelected;
  final VoidCallback onTextSelected;
  final VoidCallback onDrawingSelected;
  final StoryCardFilmState initialFilm;
  final ValueChanged<StoryCardFilmState>? onFilmChanged;
  final StoryCardType initialCardType;
  final ValueChanged<StoryCardType>? onCardTypeChanged;
  final StoryCardFaceDetector? faceDetector;
  final Future<Uint8List?> Function()? loadCharacterImage;
  final bool showEditorTools;
  final bool showGalleryButton;
  final double? guideAspectRatio;
  final int draftCount;
  final VoidCallback? onDraftsPressed;
  final StoryCardCameraPreferenceStore? preferenceStore;
  final int photoIndex;
  final int layoutVersion;

  @override
  State<StoryCardCameraStage> createState() => _StoryCardCameraStageState();
}

class _StoryCardCameraStageState extends State<StoryCardCameraStage>
    with WidgetsBindingObserver {
  final _imagePicker = ImagePicker();
  final _controlsBackdrop = BackdropKey();

  late final StoryCardCameraController _camera;
  late final StoryCardCameraPreferenceStore _preferenceStore;
  bool _isGridEnabled = false;
  bool _isLoadingGridPreference = true;
  bool _isSavingGridPreference = false;
  Object? _captureError;
  bool _isCapturing = false;
  bool _isPickingImage = false;
  bool _isStyleSelectorVisible = false;
  bool _isCardTypeSelectorVisible = false;
  bool _isEffectLoading = false;
  late StoryCardFilmState _film;
  late StoryCardType _cardType;
  StoryCardCameraEffect _effect = StoryCardCameraEffect.none;
  StoryCardCharacterAsset? _character;
  StoryCardFaceObservation? _trackedFace;
  StoryCardFaceDetector? _faceDetector;
  StoryCardCameraFaceTracker? _faceTracker;
  StoryCardFilmLook? _announcedFilmLook;
  bool _isFilmAnnouncementVisible = false;
  Timer? _filmAnnouncementFadeTimer;
  Timer? _filmAnnouncementRemovalTimer;
  Offset? _focusPoint;
  double _exposureOffset = 0;
  Timer? _focusTimer;
  Offset _gestureDisplacement = Offset.zero;
  bool _gestureHadMultiplePointers = false;
  bool _isPinching = false;
  StoryCardCameraFraming? _framing;
  Rect? _previewRect;
  Future<void>? _cameraDeactivation;
  bool _resumeAfterDeactivation = false;

  @override
  void initState() {
    super.initState();
    _film = widget.initialFilm.seed > 0
        ? widget.initialFilm
        : widget.initialFilm.copyWith(seed: StoryCardFilmSeed.now());
    _cardType = widget.initialCardType;
    _preferenceStore =
        widget.preferenceStore ??
        SharedPreferencesStoryCardCameraPreferenceStore();
    unawaited(_loadGridPreference());
    _camera = StoryCardCameraController()..addListener(_handleCameraChanged);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_camera.initialize());
  }

  Future<void> _loadGridPreference() async {
    try {
      final enabled = await _preferenceStore.readGridEnabled();
      if (mounted) {
        setState(() => _isGridEnabled = enabled);
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('격자 설정을 불러오지 못했어요.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingGridPreference = false);
      }
    }
  }

  Future<void> _toggleGrid() async {
    if (_isLoadingGridPreference || _isSavingGridPreference) {
      return;
    }
    final previous = _isGridEnabled;
    setState(() {
      _isGridEnabled = !previous;
      _isSavingGridPreference = true;
    });
    try {
      await _preferenceStore.writeGridEnabled(!previous);
    } catch (_) {
      if (mounted) {
        setState(() => _isGridEnabled = previous);
        _showSnackBar('격자 설정을 저장하지 못했어요.');
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingGridPreference = false);
      }
    }
  }

  @override
  void didUpdateWidget(covariant StoryCardCameraStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCardType != oldWidget.initialCardType &&
        widget.initialCardType != _cardType) {
      _cardType = widget.initialCardType;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _hideFocusOverlay();
      // A permission dialog temporarily removes focus during initialization.
      if (!_camera.isInitializing) unawaited(_deactivateCamera());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _hideFocusOverlay();
      unawaited(_deactivateCamera());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_resumeCamera());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _filmAnnouncementFadeTimer?.cancel();
    _filmAnnouncementRemovalTimer?.cancel();
    _focusTimer?.cancel();
    _camera.removeListener(_handleCameraChanged);
    _effect = StoryCardCameraEffect.none;
    final faceTracker = _faceTracker;
    final faceDetector = _faceDetector;
    unawaited(
      _disposeCameraResources(tracker: faceTracker, detector: faceDetector),
    );
    super.dispose();
  }

  void _handleCameraChanged() {
    if (!mounted) {
      return;
    }
    setState(() {
      if (_camera.controller != null) {
        _captureError = null;
      } else {
        _focusPoint = null;
        _trackedFace = null;
      }
    });
    if (_camera.controller != null &&
        _effect == StoryCardCameraEffect.coupleCharacter) {
      unawaited(_startFaceTracking());
    }
  }

  Future<void> _switchCamera() async {
    if (_isCapturing || _isPickingImage) {
      return;
    }
    _hideFocusOverlay();
    await _stopFaceTracking();
    await _camera.switchCamera();
  }

  Future<void> _cycleFlash() async {
    if (_isCapturing || _isPickingImage) {
      return;
    }
    await _camera.cycleFlashMode();
  }

  void _toggleStyleSelector() {
    setState(() {
      _isStyleSelectorVisible = !_isStyleSelectorVisible;
      _isCardTypeSelectorVisible = false;
    });
  }

  void _closeSelectors() {
    setState(() {
      _isStyleSelectorVisible = false;
      _isCardTypeSelectorVisible = false;
    });
  }

  void _toggleCardTypeSelector() {
    setState(() {
      _isCardTypeSelectorVisible = !_isCardTypeSelectorVisible;
      _isStyleSelectorVisible = false;
    });
  }

  void _selectCardType(StoryCardType type) {
    if (_isCapturing || _isPickingImage || type == _cardType) {
      return;
    }
    setState(() => _cardType = type);
    widget.onCardTypeChanged?.call(type);
  }

  Future<void> _selectEffect(StoryCardCameraEffect effect) async {
    if (_isCapturing ||
        _isPickingImage ||
        _isEffectLoading ||
        effect == _effect) {
      return;
    }
    if (effect == StoryCardCameraEffect.none) {
      setState(() {
        _effect = effect;
        _trackedFace = null;
      });
      await _stopFaceTracking();
      return;
    }

    setState(() {
      _isEffectLoading = true;
    });
    try {
      var character = _character;
      if (character == null) {
        final bytes = await widget.loadCharacterImage?.call();
        if (bytes == null || bytes.isEmpty) {
          throw const _CharacterUnavailableException();
        }
        character = StoryCardCharacterAsset.fromBytes(bytes);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _character = character;
        _effect = effect;
        _isEffectLoading = false;
      });
      await _startFaceTracking();
    } on _CharacterUnavailableException {
      if (mounted) {
        setState(() {
          _isEffectLoading = false;
        });
        _showSnackBar('먼저 둘의 캐릭터를 만들어 주세요.');
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isEffectLoading = false;
        });
        _showSnackBar('캐릭터 효과를 불러오지 못했어요.');
      }
    }
  }

  Future<void> _deactivateCamera() {
    _resumeAfterDeactivation = true;
    return _cameraDeactivation ??= _camera
        .deactivate(beforeDispose: _stopFaceTracking())
        .whenComplete(() => _cameraDeactivation = null);
  }

  Future<void> _resumeCamera() async {
    await _cameraDeactivation;
    if (!mounted ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        !_resumeAfterDeactivation ||
        _camera.controller != null ||
        _camera.isInitializing) {
      return;
    }
    _resumeAfterDeactivation = false;
    await _camera.initialize();
  }

  Future<void> _startFaceTracking() async {
    final controller = _camera.controller;
    if (!mounted ||
        _effect != StoryCardCameraEffect.coupleCharacter ||
        _character == null ||
        controller == null ||
        !controller.value.isInitialized) {
      return;
    }

    final detector = _obtainFaceDetector();
    final tracker = _faceTracker ??= StoryCardCameraFaceTracker(
      detector: detector,
      onFaceChanged: _handleTrackedFaceChanged,
    );
    await tracker.start(controller);
  }

  Future<void> _stopFaceTracking() async {
    await _faceTracker?.stop();
    if (mounted && _trackedFace != null) {
      setState(() {
        _trackedFace = null;
      });
    }
  }

  void _handleTrackedFaceChanged(StoryCardFaceObservation? face) {
    if (!mounted || _effect != StoryCardCameraEffect.coupleCharacter) {
      return;
    }
    setState(() {
      _trackedFace = face;
    });
  }

  StoryCardFaceDetector _obtainFaceDetector() {
    return _faceDetector ??=
        widget.faceDetector ?? StoryCardFaceDetectorFactory.create();
  }

  Future<void> _disposeCameraResources({
    required StoryCardCameraFaceTracker? tracker,
    required StoryCardFaceDetector? detector,
  }) async {
    try {
      await tracker?.dispose();
    } catch (error) {
      _logResourceDisposalFailure('tracker', error);
    }
    try {
      await detector?.close();
    } catch (error) {
      _logResourceDisposalFailure('detector', error);
    }
    _camera.dispose();
  }

  void _logResourceDisposalFailure(String resource, Object error) {
    if (kDebugMode) {
      debugPrint('Story card camera $resource disposal failed: $error');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  void _selectFilmLook(StoryCardFilmLook look) {
    if (_isCapturing || _isPickingImage) {
      return;
    }
    final nextFilm = _film.copyWith(look: look);
    if (nextFilm == _film) {
      return;
    }
    setState(() {
      _film = nextFilm;
    });
    widget.onFilmChanged?.call(nextFilm);
  }

  void _stepFilm(int delta) {
    final looks = StoryCardFilmLook.values;
    final currentIndex = looks.indexOf(_film.look);
    final nextIndex = (currentIndex + delta) % looks.length;
    final nextLook = looks[nextIndex];
    _selectFilmLook(nextLook);
    _announceFilmLook(nextLook);
  }

  void _announceFilmLook(StoryCardFilmLook look) {
    _filmAnnouncementFadeTimer?.cancel();
    _filmAnnouncementRemovalTimer?.cancel();
    setState(() {
      _announcedFilmLook = look;
      _isFilmAnnouncementVisible = true;
    });
    _filmAnnouncementFadeTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _isFilmAnnouncementVisible = false;
      });
    });
    _filmAnnouncementRemovalTimer = Timer(
      const Duration(milliseconds: 950),
      () {
        if (!mounted) {
          return;
        }
        setState(() {
          _announcedFilmLook = null;
        });
      },
    );
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _gestureDisplacement = Offset.zero;
    _gestureHadMultiplePointers = details.pointerCount > 1;
    _isPinching = details.pointerCount > 1;
    if (_isPinching) {
      _camera.beginScale();
    }
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    if (details.pointerCount > 1) {
      _gestureHadMultiplePointers = true;
      if (!_isPinching) {
        _isPinching = true;
        _camera.beginScale();
      }
      _camera.updateScale(details.scale);
      return;
    }
    if (!_gestureHadMultiplePointers) {
      _gestureDisplacement += details.focalPointDelta;
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    final action = StoryCardCameraPolicy.classifySwipe(
      displacement: _gestureDisplacement,
      velocity: details.velocity.pixelsPerSecond,
      pointerCount: _gestureHadMultiplePointers ? 2 : 1,
    );
    _gestureDisplacement = Offset.zero;
    _gestureHadMultiplePointers = false;
    _isPinching = false;

    switch (action) {
      case StoryCardCameraSwipeAction.none:
        return;
      case StoryCardCameraSwipeAction.nextFilm:
        _stepFilm(1);
        return;
      case StoryCardCameraSwipeAction.previousFilm:
        _stepFilm(-1);
        return;
      case StoryCardCameraSwipeAction.switchCamera:
        unawaited(_switchCamera());
        return;
    }
  }

  void _handlePreviewTap(TapUpDetails details, Size viewport) {
    final controller = _camera.controller;
    if (controller == null ||
        (!controller.value.focusPointSupported &&
            !controller.value.exposurePointSupported) ||
        viewport.isEmpty) {
      return;
    }

    final normalizedPoint = Offset(
      (details.localPosition.dx / viewport.width).clamp(0.0, 1.0).toDouble(),
      (details.localPosition.dy / viewport.height).clamp(0.0, 1.0).toDouble(),
    );
    final previewRect = _previewRect ?? (Offset.zero & viewport);
    if (!previewRect.contains(details.localPosition) ||
        _framing?.frameRect.contains(details.localPosition) == false) {
      return;
    }
    final cameraPoint = Offset(
      ((details.localPosition.dx - previewRect.left) / previewRect.width)
          .clamp(0.0, 1.0)
          .toDouble(),
      ((details.localPosition.dy - previewRect.top) / previewRect.height)
          .clamp(0.0, 1.0)
          .toDouble(),
    );
    setState(() {
      _focusPoint = normalizedPoint;
      _exposureOffset = _camera.exposureOffset;
    });
    _restartFocusTimer();
    unawaited(_camera.setFocusAndExposurePoint(cameraPoint));
  }

  void _handleExposureChanged(double offset) {
    setState(() {
      _exposureOffset = offset;
    });
    _camera.setExposureOffset(offset);
    _restartFocusTimer();
  }

  void _handleExposureChangeStarted() {
    _focusTimer?.cancel();
  }

  void _restartFocusTimer() {
    _focusTimer?.cancel();
    _focusTimer = Timer(const Duration(seconds: 3), _hideFocusOverlay);
  }

  void _hideFocusOverlay() {
    _focusTimer?.cancel();
    _focusTimer = null;
    if (!mounted || _focusPoint == null) {
      return;
    }
    setState(() {
      _focusPoint = null;
    });
  }

  Future<void> _capturePhoto() async {
    final controller = _camera.controller;
    if (_isCapturing ||
        _isPickingImage ||
        controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }

    setState(() {
      _isCapturing = true;
    });
    final processingTimer = Stopwatch()..start();
    try {
      final characterSide = _trackedFace?.characterSide;
      final framing = _framing;
      final mirrorHorizontally =
          controller.description.lensDirection == CameraLensDirection.front;
      await _stopFaceTracking();
      if (!mounted) {
        return;
      }
      final cameraReadyMs = processingTimer.elapsedMilliseconds;
      final image = await controller.takePicture();
      if (!mounted) {
        return;
      }
      final shutterMs = processingTimer.elapsedMilliseconds - cameraReadyMs;
      final selection = await _prepareSelection(
        image,
        characterSide: characterSide,
        mirrorHorizontally: mirrorHorizontally,
        framing: framing,
      );
      if (!mounted || selection == null) {
        return;
      }
      final preparedMs = processingTimer.elapsedMilliseconds;
      await widget.onImageSelected(selection);
      debugStoryLoopLog(
        'Camera photo handled: readyMs=$cameraReadyMs, shutterMs=$shutterMs, '
        'prepareMs=${preparedMs - cameraReadyMs - shutterMs}, '
        'applyMs=${processingTimer.elapsedMilliseconds - preparedMs}',
      );
    } on StoryCardFaceNotFoundException {
      if (mounted) {
        _showSnackBar('얼굴을 찾지 못했어요. 얼굴이 보이게 다시 찍어 주세요.');
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _captureError = error;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
        if (_effect == StoryCardCameraEffect.coupleCharacter) {
          unawaited(_startFaceTracking());
        }
      }
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isPickingImage || _isCapturing) {
      return;
    }

    setState(() {
      _isPickingImage = true;
    });
    try {
      await _stopFaceTracking();
      if (!mounted) {
        return;
      }
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (!mounted || image == null) {
        return;
      }
      final selection = await _prepareSelection(image);
      if (!mounted || selection == null) {
        return;
      }
      await widget.onImageSelected(selection);
    } on StoryCardFaceNotFoundException {
      if (mounted) {
        _showSnackBar('사진에서 얼굴을 찾지 못했어요.');
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('사진을 불러오지 못했어요.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
        if (_effect == StoryCardCameraEffect.coupleCharacter) {
          unawaited(_startFaceTracking());
        }
      }
    }
  }

  Future<StoryCardCameraSelection?> _prepareSelection(
    XFile image, {
    StoryCardCharacterSide? characterSide,
    bool mirrorHorizontally = false,
    StoryCardCameraFraming? framing,
  }) async {
    final imageBytes = await image.readAsBytes();
    if (!mounted) {
      return null;
    }
    StoryCardCharacterComposition? composition;
    if (_effect == StoryCardCameraEffect.coupleCharacter) {
      final character = _character;
      if (character == null) {
        throw const _CharacterUnavailableException();
      }
      final detector = _obtainFaceDetector();
      composition = await StoryCardFaceEffectCapture(detector: detector)
          .detectComposition(
            imagePath: image.path,
            imageBytes: imageBytes,
            character: character,
            characterSide: characterSide,
            mirrorHorizontally: mirrorHorizontally,
          );
    }

    return StoryCardCameraSelection(
      imageBytes: imageBytes,
      film: _film,
      cardType: _cardType,
      characterComposition: composition,
      mirrorHorizontally: mirrorHorizontally,
      framing: framing,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _camera.controller;
    return LayoutBuilder(
      builder: (context, constraints) {
        final aspectRatio =
            widget.guideAspectRatio ??
            StoryCardLayout.fromSize(
              type: _cardType,
              size: _cardType.previewSizeFor(widget.layoutVersion),
              layoutVersion: widget.layoutVersion,
            ).photoAspectRatio(widget.photoIndex);
        final landscape = AppLandscapeLayout.of(context);
        final panes = landscape.panes(
          constraints.biggest,
          primaryFraction: .72,
          minimumPrimaryWidth: 180,
          minimumSecondaryWidth: 124,
          minimumHeight: 120,
          padding: 12,
        );
        final inspectorOpen =
            landscape.isLandscape &&
            (_isStyleSelectorVisible || _isCardTypeSelectorVisible);
        final controlsRegion =
            panes?.secondary ?? landscape.safeRegion(constraints.biggest);
        final guideRegion = landscape.hasSeparatingFeature
            ? panes?.primary ??
                  Rect.fromLTRB(
                    controlsRegion.left,
                    controlsRegion.top,
                    controlsRegion.right - 136,
                    controlsRegion.bottom,
                  )
            : inspectorOpen
            ? Rect.fromLTRB(
                0,
                0,
                constraints.maxWidth - 324,
                constraints.maxHeight,
              )
            : null;
        final guideRect = StoryCardCameraLayout.previewRect(
          viewport: constraints.biggest,
          safeInsets: MediaQuery.paddingOf(context),
          aspectRatio: aspectRatio,
          availableRegion: guideRegion,
        );
        return ColoredBox(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!guideRect.isEmpty) ...[
                if (controller != null && controller.value.isInitialized)
                  _CoveringCameraPreview(
                    controller: controller,
                    film: _film,
                    character: _character,
                    trackedFace: _trackedFace,
                    photoFrame: guideRect,
                    onFramingChanged: (framing, rect) {
                      _framing = framing;
                      _previewRect = rect;
                    },
                    onPointerDown: (_) => _camera.addPointer(),
                    onPointerUp: (_) => _camera.removePointer(),
                    onPointerCancel: (_) => _camera.removePointer(),
                    onScaleStart: _handleScaleStart,
                    onScaleUpdate: _handleScaleUpdate,
                    onScaleEnd: _handleScaleEnd,
                    onTapUp: _handlePreviewTap,
                  )
                else
                  _CameraUnavailable(error: _captureError ?? _camera.error),
                _StoryCardCameraCropGuide(
                  frame: guideRect,
                  isGridEnabled: _isGridEnabled,
                ),
                if (_focusPoint case final focusPoint?)
                  StoryCardCameraFocusOverlay(
                    normalizedPoint: focusPoint,
                    exposureOffset: _exposureOffset,
                    minimumExposureOffset: _camera.minimumExposureOffset,
                    maximumExposureOffset: _camera.maximumExposureOffset,
                    onExposureChanged: _handleExposureChanged,
                    onExposureChangeStarted: _handleExposureChangeStarted,
                    onExposureChangeEnded: _restartFocusTimer,
                  ),
              ],
              if (_isStyleSelectorVisible || _isCardTypeSelectorVisible)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _closeSelectors,
                    child: const SizedBox.expand(),
                  ),
                ),
              SafeArea(
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.topLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppGlassIconButton(
                            buttonKey: const ValueKey(
                              'story-card-camera-close',
                            ),
                            tooltip:
                                _isStyleSelectorVisible ||
                                    _isCardTypeSelectorVisible
                                ? '선택 닫기'
                                : '나가기',
                            onPressed:
                                _isStyleSelectorVisible ||
                                    _isCardTypeSelectorVisible
                                ? _closeSelectors
                                : widget.onBack,
                            icon: const Icon(Icons.close, size: 30),
                          ),
                          if (widget.onDraftsPressed case final onPressed?)
                            _CameraDraftsButton(
                              count: widget.draftCount,
                              onPressed: onPressed,
                            ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppGlassIconButton(
                            buttonKey: const ValueKey(
                              'story-card-camera-grid-toggle',
                            ),
                            tooltip: _isGridEnabled ? '격자 끄기' : '격자 켜기',
                            selected: _isGridEnabled,
                            onPressed:
                                _isLoadingGridPreference ||
                                    _isSavingGridPreference
                                ? null
                                : _toggleGrid,
                            icon: const Icon(Icons.grid_3x3, size: 25),
                          ),
                          AppGlassIconButton(
                            buttonKey: const ValueKey(
                              'story-card-camera-flash',
                            ),
                            tooltip: _flashTooltip(_camera.flashMode),
                            onPressed: _camera.canChangeFlash
                                ? _cycleFlash
                                : null,
                            icon: Icon(_flashIcon(_camera.flashMode), size: 27),
                          ),
                        ],
                      ),
                    ),
                    if (!_isStyleSelectorVisible && !_isCardTypeSelectorVisible)
                      Align(
                        alignment: AppLandscapeLayout.of(context).isLandscape
                            ? Alignment.centerRight
                            : Alignment.bottomCenter,
                        child: Padding(
                          padding: !landscape.hasSeparatingFeature
                              ? EdgeInsets.zero
                              : EdgeInsets.only(
                                  top: math.max(
                                    0,
                                    controlsRegion.top -
                                        MediaQuery.paddingOf(context).top,
                                  ),
                                  bottom: math.max(
                                    0,
                                    constraints.maxHeight -
                                        controlsRegion.bottom -
                                        MediaQuery.paddingOf(context).bottom,
                                  ),
                                  right: math.max(
                                    0,
                                    constraints.maxWidth -
                                        controlsRegion.right -
                                        MediaQuery.paddingOf(context).right,
                                  ),
                                ),
                          child: BackdropGroup(
                            backdropKey: _controlsBackdrop,
                            child: _CameraBottomControls(
                              compact:
                                  !landscape.isLandscape &&
                                  constraints.maxHeight -
                                          MediaQuery.paddingOf(context).bottom -
                                          guideRect.bottom <
                                      StoryCardCameraLayout.controlsHeight,
                              canCapture:
                                  !guideRect.isEmpty &&
                                  controller != null &&
                                  controller.value.isInitialized &&
                                  !_isCapturing &&
                                  !_isPickingImage,
                              isCapturing: _isCapturing,
                              isPickingImage: _isPickingImage,

                              canSwitchCamera:
                                  _camera.alternateCamera != null ||
                                  _camera.isSwitching,
                              isSwitchingCamera: _camera.isSwitching,
                              onGalleryPressed: widget.showGalleryButton
                                  ? _pickFromGallery
                                  : null,
                              onCapturePressed: _capturePhoto,
                              onSwitchCameraPressed: _switchCamera,
                              showFrameButton: widget.showEditorTools,
                              cardType: _cardType,
                              onFramePressed: _toggleCardTypeSelector,
                              onMorePressed: _toggleStyleSelector,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.showEditorTools && _isStyleSelectorVisible)
                StoryCardBottomPanel(
                  child: StoryCardCameraStyleSelector(
                    key: const ValueKey('story-card-camera-film-selector'),
                    selectedFilmLook: _film.look,
                    selectedEffect: _effect,
                    isEffectLoading: _isEffectLoading,
                    onFilmLookChanged: _selectFilmLook,
                    onEffectChanged: (effect) =>
                        unawaited(_selectEffect(effect)),
                  ),
                ),
              if (widget.showEditorTools && _isCardTypeSelectorVisible)
                StoryCardBottomPanel(
                  child: StoryCardTypePicker(
                    key: const ValueKey('story-card-camera-type-selector'),
                    selectedType: _cardType,
                    onSelected: _selectCardType,
                    keyPrefix: 'story-card-camera-type',
                  ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOut,
                      opacity: _isFilmAnnouncementVisible ? 1 : 0,
                      child: _announcedFilmLook == null
                          ? const SizedBox.shrink()
                          : _FilmLookAnnouncement(look: _announcedFilmLook!),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CameraDraftsButton extends StatelessWidget {
  const _CameraDraftsButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          key: const ValueKey('story-card-camera-drafts'),
          tooltip: '임시 저장 카드',
          onPressed: onPressed,
          color: Colors.white,
          icon: const Icon(LucideIcons.archive, size: 27),
        ),
        if (count > 0)
          Positioned(
            right: 1,
            top: 1,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Center(
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StoryCardCameraCropGuide extends StatelessWidget {
  const _StoryCardCameraCropGuide({
    required this.frame,
    required this.isGridEnabled,
  });

  final Rect frame;
  final bool isGridEnabled;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _CameraCropMaskPainter(frame: frame)),
            ),
            Positioned.fromRect(
              rect: frame,
              child: SizedBox(
                key: const ValueKey('story-card-camera-crop-guide'),
                child: isGridEnabled
                    ? const StoryCardCameraGrid(
                        key: ValueKey('story-card-camera-grid'),
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraCropMaskPainter extends CustomPainter {
  const _CameraCropMaskPainter({required this.frame});

  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final frameShape = RRect.fromRectAndRadius(frame, const Radius.circular(2));
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(frameShape);
    canvas.drawPath(mask, Paint()..color = const Color(0x38000000));
    canvas.drawRRect(
      frameShape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xE6FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _CameraCropMaskPainter oldDelegate) {
    return oldDelegate.frame != frame;
  }
}

class _CameraBottomControls extends StatelessWidget {
  const _CameraBottomControls({
    required this.compact,
    required this.canCapture,
    required this.isCapturing,
    required this.isPickingImage,
    required this.canSwitchCamera,
    required this.isSwitchingCamera,
    required this.onGalleryPressed,
    required this.onCapturePressed,
    required this.onSwitchCameraPressed,
    required this.showFrameButton,
    required this.cardType,
    required this.onFramePressed,
    required this.onMorePressed,
  });

  final bool canCapture;
  final bool compact;
  final bool isCapturing;
  final bool isPickingImage;
  final bool canSwitchCamera;
  final bool isSwitchingCamera;
  final VoidCallback? onGalleryPressed;
  final VoidCallback onCapturePressed;
  final VoidCallback onSwitchCameraPressed;
  final bool showFrameButton;
  final StoryCardType cardType;
  final VoidCallback onFramePressed;
  final VoidCallback onMorePressed;

  @override
  Widget build(BuildContext context) {
    final busy = isCapturing || isPickingImage;
    if (compact) {
      return SizedBox(
        height: 96,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (onGalleryPressed != null)
                _CameraAuxiliaryButton(
                  key: const ValueKey('story-card-camera-gallery'),
                  tooltip: '갤러리',
                  onPressed: busy ? null : onGalleryPressed,
                  child: const Icon(
                    LucideIcons.image,
                    color: Colors.white,
                    size: 24,
                  ),
                )
              else
                const SizedBox.square(dimension: 54),
              if (showFrameButton)
                _CameraAuxiliaryButton(
                  key: const ValueKey('story-card-type-tool'),
                  tooltip: '프레임',
                  onPressed: busy ? null : onFramePressed,
                  child: StoryCardTypeIcon(
                    type: cardType,
                    size: 28,
                    color: Colors.white,
                  ),
                )
              else
                const SizedBox.square(dimension: 54),
              _CaptureButton(
                isEnabled: canCapture,
                isCapturing: isCapturing,
                onPressed: onCapturePressed,
              ),
              if (showFrameButton)
                _CameraAuxiliaryButton(
                  key: const ValueKey('story-card-camera-more-tools'),
                  tooltip: '더보기',
                  onPressed: busy ? null : onMorePressed,
                  child: const Icon(
                    Icons.apps_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                )
              else
                const SizedBox.square(dimension: 54),
              if (canSwitchCamera)
                _CameraAuxiliaryButton(
                  key: const ValueKey('story-card-camera-switch'),
                  tooltip: '카메라 전환',
                  onPressed: isSwitchingCamera || busy
                      ? null
                      : onSwitchCameraPressed,
                  child: const Icon(
                    LucideIcons.refreshCcw,
                    color: Colors.white,
                    size: 29,
                  ),
                )
              else
                const SizedBox.square(dimension: 54),
            ],
          ),
        ),
      );
    }
    if (AppLandscapeLayout.of(context).isLandscape) {
      return SizedBox(
        width: 124,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 56, 8, 12),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showFrameButton)
                    _CameraAuxiliaryButton(
                      key: const ValueKey('story-card-type-tool'),
                      tooltip: '프레임',
                      onPressed: busy ? null : onFramePressed,
                      child: StoryCardTypeIcon(
                        type: cardType,
                        size: 28,
                        color: Colors.white,
                      ),
                    ),
                  const SizedBox(height: 12),
                  _CaptureButton(
                    isEnabled: canCapture,
                    isCapturing: isCapturing,
                    onPressed: onCapturePressed,
                  ),
                  const SizedBox(height: 12),
                  if (showFrameButton)
                    _CameraAuxiliaryButton(
                      key: const ValueKey('story-card-camera-more-tools'),
                      tooltip: '더보기',
                      onPressed: busy ? null : onMorePressed,
                      child: const Icon(
                        Icons.apps_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onGalleryPressed != null)
                        _CameraAuxiliaryButton(
                          key: const ValueKey('story-card-camera-gallery'),
                          tooltip: '갤러리',
                          onPressed: busy ? null : onGalleryPressed,
                          child: const Icon(
                            LucideIcons.image,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      if (onGalleryPressed != null && canSwitchCamera)
                        const SizedBox(height: 12),
                      if (canSwitchCamera)
                        _CameraAuxiliaryButton(
                          key: const ValueKey('story-card-camera-switch'),
                          tooltip: '카메라 전환',
                          onPressed: isSwitchingCamera || busy
                              ? null
                              : onSwitchCameraPressed,
                          child: const Icon(
                            Icons.cameraswitch_outlined,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      height: StoryCardCameraLayout.controlsHeight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
        child: Column(
          children: [
            SizedBox(
              height: 80,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (showFrameButton)
                    _CameraAuxiliaryButton(
                      key: const ValueKey('story-card-type-tool'),
                      tooltip: '프레임',
                      onPressed: busy ? null : onFramePressed,
                      child: StoryCardTypeIcon(
                        type: cardType,
                        size: 28,
                        color: Colors.white,
                      ),
                    )
                  else
                    const SizedBox.square(dimension: 54),
                  _CaptureButton(
                    isEnabled: canCapture,
                    isCapturing: isCapturing,
                    onPressed: onCapturePressed,
                  ),
                  if (showFrameButton)
                    _CameraAuxiliaryButton(
                      key: const ValueKey('story-card-camera-more-tools'),
                      tooltip: '더보기',
                      onPressed: busy ? null : onMorePressed,
                      child: const Icon(
                        Icons.apps_rounded,
                        color: Colors.white,
                        size: 27,
                      ),
                    )
                  else
                    const SizedBox.square(dimension: 54),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (onGalleryPressed != null)
                  _CameraAuxiliaryButton(
                    key: const ValueKey('story-card-camera-gallery'),
                    tooltip: '갤러리',
                    onPressed: busy ? null : onGalleryPressed,
                    child: isPickingImage
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            LucideIcons.image,
                            color: Colors.white,
                            size: 27,
                          ),
                  )
                else
                  const SizedBox.square(dimension: 54),
                if (canSwitchCamera)
                  _CameraAuxiliaryButton(
                    key: const ValueKey('story-card-camera-switch'),
                    tooltip: '카메라 전환',
                    onPressed: isSwitchingCamera || busy
                        ? null
                        : onSwitchCameraPressed,
                    child: isSwitchingCamera
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            LucideIcons.refreshCcw,
                            color: Colors.white,
                            size: 29,
                          ),
                  )
                else
                  const SizedBox.square(dimension: 54),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraAuxiliaryButton extends StatelessWidget {
  const _CameraAuxiliaryButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    return SizedBox.square(
      dimension: 54,
      child: AppGlassIconButton(
        standalone: true,
        shareBackdrop: true,
        useNativeBackdrop: true,
        tooltip: tooltip,
        onPressed: onPressed,
        icon: AnimatedOpacity(
          opacity: isEnabled ? 1 : 0.45,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 160),
          child: child,
        ),
      ),
    );
  }
}

class _CoveringCameraPreview extends StatelessWidget {
  const _CoveringCameraPreview({
    required this.controller,
    required this.film,
    required this.character,
    required this.trackedFace,
    required this.onPointerDown,
    required this.onPointerUp,
    required this.onPointerCancel,
    required this.onScaleStart,
    required this.onScaleUpdate,
    required this.onScaleEnd,
    required this.onTapUp,
    required this.photoFrame,
    required this.onFramingChanged,
  });

  final CameraController controller;
  final StoryCardFilmState film;
  final StoryCardCharacterAsset? character;
  final StoryCardFaceObservation? trackedFace;
  final PointerDownEventListener onPointerDown;
  final PointerUpEventListener onPointerUp;
  final PointerCancelEventListener onPointerCancel;
  final GestureScaleStartCallback onScaleStart;
  final GestureScaleUpdateCallback onScaleUpdate;
  final GestureScaleEndCallback onScaleEnd;
  final void Function(TapUpDetails details, Size viewport) onTapUp;
  final Rect? photoFrame;
  final void Function(StoryCardCameraFraming framing, Rect previewRect)
  onFramingChanged;

  @override
  Widget build(BuildContext context) {
    return Listener(
      key: const ValueKey('story-card-camera-preview'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: onPointerDown,
      onPointerUp: onPointerUp,
      onPointerCancel: onPointerCancel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ValueListenableBuilder<CameraValue>(
            valueListenable: controller,
            builder: (context, value, child) {
              final rawSize = value.previewSize;
              if (rawSize == null || rawSize.isEmpty) {
                return const SizedBox.expand();
              }
              final orientation =
                  value.previewPauseOrientation ??
                  value.lockedCaptureOrientation ??
                  value.deviceOrientation;
              final isLandscape =
                  orientation == DeviceOrientation.landscapeLeft ||
                  orientation == DeviceOrientation.landscapeRight;
              final previewSize = isLandscape
                  ? rawSize
                  : Size(rawSize.height, rawSize.width);
              final frame = photoFrame ?? (Offset.zero & constraints.biggest);
              final framing = StoryCardCameraFraming(
                previewSize: previewSize,
                viewportSize: constraints.biggest,
                frameRect: frame,
              );
              final previewRect = framing.previewRect;
              onFramingChanged(framing, previewRect);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => onTapUp(details, constraints.biggest),
                onScaleStart: onScaleStart,
                onScaleUpdate: onScaleUpdate,
                onScaleEnd: onScaleEnd,
                child: ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fromRect(
                        rect: previewRect,
                        child: StoryCardFilmFilteredPreview(
                          film: film,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CameraPreview(controller),
                              if (character case final character?)
                                if (trackedFace case final trackedFace?)
                                  StoryCardCameraCharacterOverlay(
                                    face: trackedFace,
                                    character: character,
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FilmLookAnnouncement extends StatelessWidget {
  const _FilmLookAnnouncement({required this.look});

  final StoryCardFilmLook look;

  @override
  Widget build(BuildContext context) {
    return Text(
      look.label,
      key: const ValueKey('story-card-camera-film-announcement'),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        shadows: [
          Shadow(color: Color(0xB3000000), blurRadius: 8),
          Shadow(color: Color(0x66000000), blurRadius: 2),
        ],
      ),
    );
  }
}

IconData _flashIcon(FlashMode mode) {
  return switch (mode) {
    FlashMode.off => Icons.flash_off_rounded,
    FlashMode.auto => Icons.flash_auto_rounded,
    FlashMode.always => Icons.flash_on_rounded,
    FlashMode.torch => Icons.flashlight_on_rounded,
  };
}

String _flashTooltip(FlashMode mode) {
  return switch (mode) {
    FlashMode.off => '플래시 끔',
    FlashMode.auto => '플래시 자동',
    FlashMode.always => '플래시 켬',
    FlashMode.torch => '플래시 조명',
  };
}

class _CaptureButton extends StatefulWidget {
  const _CaptureButton({
    required this.isEnabled,
    required this.isCapturing,
    required this.onPressed,
  });

  final bool isEnabled;
  final bool isCapturing;
  final VoidCallback onPressed;

  @override
  State<_CaptureButton> createState() => _CaptureButtonState();
}

class _CaptureButtonState extends State<_CaptureButton> {
  var _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value || !mounted) {
      return;
    }
    setState(() {
      _isPressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.isEnabled && !widget.isCapturing;
    return Tooltip(
      message: '촬영',
      child: Semantics(
        button: true,
        enabled: isEnabled,
        label: '촬영',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isEnabled ? widget.onPressed : null,
          onTapDown: isEnabled ? (_) => _setPressed(true) : null,
          onTapUp: isEnabled ? (_) => _setPressed(false) : null,
          onTapCancel: isEnabled ? () => _setPressed(false) : null,
          child: SizedBox.square(
            key: const ValueKey('story-card-camera-capture'),
            dimension: 80,
            child: Center(
              child: AnimatedScale(
                scale: _isPressed ? 0.94 : 1,
                duration: const Duration(milliseconds: 100),
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: widget.isEnabled ? 1 : 0.45,
                  duration: const Duration(milliseconds: 160),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0x59000000), blurRadius: 8),
                      ],
                    ),
                    child: SizedBox.square(
                      dimension: 76,
                      child: widget.isCapturing
                          ? const Center(
                              child: SizedBox.square(
                                dimension: 24,
                                child: CircularProgressIndicator(
                                  color: Color(0xB3000000),
                                  strokeWidth: 2.5,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable({this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          error == null
              ? '카메라를 준비하고 있어요.'
              : '카메라를 사용할 수 없어요.\n갤러리, 텍스트 또는 그리기로 시작해 주세요.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

class _CharacterUnavailableException implements Exception {
  const _CharacterUnavailableException();
}
