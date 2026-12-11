import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_capture.dart';

void main() {
  for (final dpr in [1.0, 243 / 160]) {
    testWidgets('페이지 진입 후 캡처 전경이 복구된다: DPR $dpr', (tester) async {
      tester.view
        ..devicePixelRatio = dpr
        ..physicalSize = Size(1264 * dpr, 790 * dpr);
      addTearDown(tester.view.reset);
      final boundaryKey = GlobalKey();
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            home: const Scaffold(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      navigatorKey.currentState!.push(
        CupertinoPageRoute<void>(
          builder: (_) => const Scaffold(
            body: Stack(
              children: [
                Positioned(
                  right: 12,
                  bottom: 40,
                  width: 72,
                  height: 196,
                  child: ClipRect(
                    child: SingleChildScrollView(child: _CaptureContent()),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(await _redPixels(tester, boundaryKey), greaterThan(5000));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('화면 밖의 유지된 캡처도 이동 후 다시 그린다', (tester) async {
    final boundaryKey = GlobalKey();
    final translation = ValueNotifier(const Offset(900, 0));
    addTearDown(translation.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: boundaryKey,
          child: Scaffold(
            body: ClipRect(
              child: ValueListenableBuilder<Offset>(
                valueListenable: translation,
                child: const RepaintBoundary(
                  child: SizedBox(width: 72, child: _CaptureContent()),
                ),
                builder: (_, offset, child) => Transform.translate(
                  offset: offset,
                  child: Align(alignment: Alignment.topLeft, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(await _redPixels(tester, boundaryKey), 0);
    translation.value = const Offset(40, 40);
    await tester.pumpAndSettle();
    expect(await _redPixels(tester, boundaryKey), greaterThan(5000));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _CaptureContent extends StatelessWidget {
  const _CaptureContent();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 196,
    child: Padding(
      padding: EdgeInsets.all(6),
      child: AppGlassCapture(child: ColoredBox(color: Color(0xFFFF0000))),
    ),
  );
}

Future<int> _redPixels(
  WidgetTester tester,
  GlobalKey boundaryKey,
) async => (await tester.runAsync(() async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage();
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var red = 0;
    for (var i = 0; i < data.lengthInBytes; i += 4) {
      if (data.getUint8(i) > 200 && data.getUint8(i + 1) < 20) red++;
    }
    return red;
  } finally {
    image.dispose();
  }
}))!;
