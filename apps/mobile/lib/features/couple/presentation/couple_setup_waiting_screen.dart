import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../../account/presentation/setup_account_button.dart';
import 'widgets/waiting_doodle_pad.dart';
import 'widgets/waiting_feature_artwork.dart';

class CoupleSetupWaitingScreen extends StatefulWidget {
  const CoupleSetupWaitingScreen({super.key});

  @override
  State<CoupleSetupWaitingScreen> createState() =>
      _CoupleSetupWaitingScreenState();
}

class _CoupleSetupWaitingScreenState extends State<CoupleSetupWaitingScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _scene;
  late final AnimationController _dots;
  WaitingFeature _feature = WaitingFeature.character;
  bool _reducedMotion = false;
  bool _tickerEnabled = true;
  bool _foreground = true;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _scene = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    )..addStatusListener(_onSceneStatus);
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncPlayback();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncPlayback();
  }

  void _syncPlayback() {
    final playing = !_reducedMotion && _tickerEnabled && _foreground;
    if (playing && !_touching) {
      if (!_scene.isAnimating) _scene.forward();
    } else {
      _scene.stop();
    }
    if (playing) {
      if (!_dots.isAnimating) _dots.repeat();
    } else {
      _dots.stop();
    }
  }

  void _onSceneStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _navigate(1);
  }

  void _navigate(int direction) {
    setState(() {
      final features = WaitingFeature.values;
      _feature = features[(_feature.index + direction) % features.length];
    });
    _scene.value = 0;
    _syncPlayback();
  }

  void _onInteraction(bool touching) {
    _touching = touching;
    _syncPlayback();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scene.dispose();
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const statusStyle = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: 14,
      height: 1.4,
      color: AppColors.textPrimary,
    );
    final captionStyle = AppTextStyles.homeBodyMedium.copyWith(
      fontFamily: AppTypography.fontFamily,
    );

    return Scaffold(
      bottomNavigationBar: const SafeArea(
        top: false,
        child: SetupAccountButton(connected: true),
      ),
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(constraints.maxWidth, 520.0);
            final height = constraints.maxHeight;
            final textScaler = MediaQuery.textScalerOf(context);
            final statusHeight = _textHeight(
              '상대방이 설정 중입니다',
              statusStyle,
              textScaler,
              width - 96,
            );
            final captionHeight = _textHeight(
              _feature.caption,
              captionStyle,
              textScaler,
              width - 32,
            );
            final statusTop = height * .105;
            final pictureTop = math.max(
              height * .19,
              statusTop + statusHeight + 20,
            );
            final captionTop = math.min(
              height * .80,
              height - captionHeight - 16,
            );
            final pictureHeight = math.max(
              0.0,
              math.min(width * .92 * 720 / 560, captionTop - pictureTop - 16),
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                Center(
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: Stack(
                      children: [
                        Positioned(
                          top: statusTop,
                          left: 48,
                          right: 48,
                          child: Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                const Text(
                                  '상대방이 설정 중입니다',
                                  key: Key('waiting-status-label'),
                                  style: statusStyle,
                                  textAlign: TextAlign.center,
                                ),
                                Positioned(
                                  top: 0,
                                  right: -textScaler.scale(24),
                                  width: textScaler.scale(22),
                                  child: ExcludeSemantics(
                                    child: AnimatedBuilder(
                                      animation: _dots,
                                      builder: (context, _) => Text(
                                        _reducedMotion
                                            ? '...'
                                            : '.' *
                                                  (1 +
                                                      (_dots.value * 3)
                                                          .floor()),
                                        style: statusStyle,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: pictureTop,
                          left: (width - pictureHeight * 560 / 720) / 2,
                          width: pictureHeight * 560 / 720,
                          height: pictureHeight,
                          child: WaitingFeatureArtwork(
                            feature: _feature,
                            progress: _scene,
                            reducedMotion: _reducedMotion,
                          ),
                        ),
                        Positioned(
                          top: captionTop,
                          left: 16,
                          right: 16,
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _feature.caption,
                              style: captionStyle,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                WaitingDoodlePad(
                  onPrevious: () => _navigate(-1),
                  onNext: () => _navigate(1),
                  onInteractionChanged: _onInteraction,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  double _textHeight(
    String text,
    TextStyle style,
    TextScaler scaler,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
    )..layout(maxWidth: math.max(1, width));
    final height = painter.height;
    painter.dispose();
    return height;
  }
}
