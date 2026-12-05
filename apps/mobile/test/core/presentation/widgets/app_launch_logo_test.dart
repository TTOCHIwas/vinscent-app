import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_launch_logo.dart';

void main() {
  testWidgets('renders drawing, paint, hug, bounce and breathing frames', (
    tester,
  ) async {
    final clock = _Clock();
    await tester.pumpWidget(
      AppLaunchTimeline(
        clock: clock,
        child: const MaterialApp(
          home: Scaffold(body: Center(child: AppLaunchLogo())),
        ),
      ),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.descendant(
        of: find.byType(AppLaunchLogo),
        matching: find.byType(RepaintBoundary),
      ),
    );
    final coloredPixels = <int>[];
    for (final milliseconds in [
      0,
      200,
      600,
      900,
      1300,
      1620,
      1900,
      2180,
      3500,
    ]) {
      clock.time = Duration(milliseconds: milliseconds);
      await tester.pump(const Duration(milliseconds: 16));
      final bytes = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        image.dispose();
        return bytes;
      }))!;
      var painted = 0;
      for (var offset = 3; offset < bytes.lengthInBytes; offset += 4) {
        if (bytes.getUint8(offset) > 20) painted++;
      }
      coloredPixels.add(painted);
      expect(tester.takeException(), isNull);
    }
    expect(coloredPixels.first, 0);
    expect(coloredPixels[2], greaterThan(coloredPixels[1]));
    expect(coloredPixels[7], greaterThan(2000));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'reduced motion shows the complete logo without a running ticker',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(body: Center(child: AppLaunchLogo())),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppLaunchLogo), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
    },
  );
}

class _Clock implements Stopwatch {
  Duration time = Duration.zero;

  @override
  int get elapsedMicroseconds => time.inMicroseconds;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
