import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/story_loop_fixtures.dart';
import 'calendar_screen_test_support.dart';

void main() {
  for (final hinge in [
    const Rect.fromLTWH(0, 350, 800, 20),
    const Rect.fromLTWH(500, 0, 20, 720),
  ]) {
    testWidgets('compact calendar avoids separating feature $hinge', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 720);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpCalendar(
        tester,
        repository: FakeStoryLoopReadRepository(),
        displayFeatures: [
          ui.DisplayFeature(
            bounds: hinge,
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureHalfOpened,
          ),
        ],
      );
      final viewport = tester.getRect(
        find.byKey(const Key('calendar-scroll-view')),
      );
      expect(viewport.overlaps(hinge), isFalse);
      expect(tester.takeException(), isNull);
    });
  }
}
