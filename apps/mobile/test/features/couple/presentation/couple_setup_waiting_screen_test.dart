// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/drawing/app_drawing_painter.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/core/theme/app_typography.dart';
import 'package:vinscent/features/couple/presentation/couple_setup_waiting_screen.dart';
import 'package:vinscent/features/couple/presentation/widgets/waiting_feature_artwork.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Pretendard')
          ..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))
          ..addFont(rootBundle.load('assets/fonts/Pretendard-Medium.otf')))
        .load();
  });
  testWidgets('cycles all four fixed captions forever', (tester) async {
    await _pump(tester);
    for (var cycle = 0; cycle < 2; cycle++) {
      for (final feature in WaitingFeature.values) {
        expect(
          tester
              .widget<WaitingFeatureArtwork>(find.byType(WaitingFeatureArtwork))
              .feature,
          feature,
        );
        expect(find.text(feature.caption), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 4501));
        await tester.pump();
      }
    }
    expect(find.text(WaitingFeature.character.caption), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('short taps wrap both ways without leaving ink', (tester) async {
    await _pump(tester);
    await tester.tapAt(const Offset(40, 400));
    await tester.pump();
    expect(find.text(WaitingFeature.calendar.caption), findsOneWidget);
    await tester.tapAt(const Offset(350, 400));
    await tester.pump();
    expect(find.text(WaitingFeature.character.caption), findsOneWidget);
    expect(_ink(tester).strokes, isEmpty);
  });

  testWidgets('drawing pauses the scene, persists on navigation and undoes', (
    tester,
  ) async {
    await _pump(tester);
    await tester.pump(const Duration(milliseconds: 4000));
    final gesture = await tester.startGesture(const Offset(60, 390));
    await gesture.moveTo(const Offset(130, 450));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(WaitingFeature.character.caption), findsOneWidget);
    expect(_ink(tester).strokes.single.color, Colors.black);
    await gesture.up(timeStamp: const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text(WaitingFeature.character.caption), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 501));
    await tester.pump();
    expect(find.text(WaitingFeature.voice.caption), findsOneWidget);
    expect(_ink(tester).strokes, hasLength(1));
    await tester.tapAt(const Offset(350, 400));
    await tester.pump();
    expect(_ink(tester).strokes, hasLength(1));
    await tester.tap(find.byTooltip('낙서 되돌리기'));
    await tester.pump();
    expect(_ink(tester).strokes, isEmpty);
    expect(find.text(WaitingFeature.cards.caption), findsOneWidget);
  });

  testWidgets('long holds and cancellation resume without navigation', (
    tester,
  ) async {
    await _pump(tester);
    var gesture = await tester.startGesture(const Offset(350, 400));
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.up(timeStamp: const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text(WaitingFeature.character.caption), findsOneWidget);
    gesture = await tester.startGesture(const Offset(350, 400));
    await gesture.cancel();
    await tester.pump();
    expect(find.text(WaitingFeature.character.caption), findsOneWidget);
    expect(_ink(tester).strokes, isEmpty);
    await tester.pump(const Duration(milliseconds: 4501));
    await tester.pump();
    expect(find.text(WaitingFeature.voice.caption), findsOneWidget);
  });

  testWidgets('backgrounding pauses and resumes the current scene', (
    tester,
  ) async {
    await _pump(tester);
    await tester.pump(const Duration(seconds: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(seconds: 8));
    expect(find.text(WaitingFeature.character.caption), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2501));
    await tester.pump();
    expect(find.text(WaitingFeature.voice.caption), findsOneWidget);
  });

  testWidgets('dots animate without moving the centered status label', (
    tester,
  ) async {
    await _pump(tester);
    final label = find.byKey(const Key('waiting-status-label'));
    final original = tester.getRect(label);
    expect(original.center.dx, closeTo(195, .01));
    expect(find.text('.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('..'), findsOneWidget);
    expect(tester.getRect(label), original);
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('...'), findsOneWidget);
    expect(tester.getRect(label), original);
  });

  testWidgets('reduced motion stays still and supports accessible navigation', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, reducedMotion: true);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    expect(find.text('...'), findsOneWidget);
    final surface = tester.getSemantics(find.bySemanticsLabel('자유롭게 낙서하는 공간'));
    surface.owner!.performAction(surface.id, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(find.text(WaitingFeature.voice.caption), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
    semantics.dispose();
  });

  testWidgets('doodles are discarded when the waiting screen is left', (
    tester,
  ) async {
    await _pump(tester);
    await tester.dragFrom(const Offset(60, 390), const Offset(100, 50));
    await tester.pump();
    expect(_ink(tester).strokes, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester);
    expect(_ink(tester).strokes, isEmpty);
  });

  for (final size in [
    const Size(320, 480),
    const Size(640, 360),
    const Size(1024, 768),
  ]) {
    testWidgets('fits all scenes with doubled text at $size', (tester) async {
      await _pump(tester, size: size, reducedMotion: true, textScale: 2);
      for (final feature in WaitingFeature.values) {
        final caption = find.text(feature.caption);
        expect(caption, findsOneWidget);
        final rect = tester.getRect(caption);
        expect(rect.bottom, lessThanOrEqualTo(size.height));
        final artwork = tester.getRect(find.byType(WaitingFeatureArtwork));
        expect(artwork.bottom, lessThan(rect.top));
        expect(artwork.height, greaterThan(0));
        expect(tester.takeException(), isNull);
        final text = tester.widget<Text>(caption);
        expect(text.style!.fontFamily, AppTypography.fontFamily);
        await tester.tapAt(Offset(size.width - 30, size.height / 2));
        await tester.pump();
      }
    });
  }
}

AppDrawingPainter _ink(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(find.byKey(const Key('waiting-doodle-canvas')))
            .painter!
        as AppDrawingPainter;

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  bool reducedMotion = false,
  double textScale = 1,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: reducedMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const CoupleSetupWaitingScreen(),
      ),
    ),
  );
  await tester.pump();
}
