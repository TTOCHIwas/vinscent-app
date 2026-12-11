import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/layout/app_landscape_layout.dart';

void main() {
  test('컷아웃·평평한 접힘은 화면 분리가 아니며 경첩·반접힘만 화면을 분리한다', () {
    for (final (type, state, separates) in [
      (ui.DisplayFeatureType.cutout, ui.DisplayFeatureState.unknown, false),
      (ui.DisplayFeatureType.fold, ui.DisplayFeatureState.unknown, false),
      (ui.DisplayFeatureType.fold, ui.DisplayFeatureState.postureFlat, false),
      (
        ui.DisplayFeatureType.fold,
        ui.DisplayFeatureState.postureHalfOpened,
        true,
      ),
      (ui.DisplayFeatureType.hinge, ui.DisplayFeatureState.unknown, true),
    ]) {
      final layout = AppLandscapeLayout(
        viewport: const Size(411, 891),
        features: [
          ui.DisplayFeature(
            bounds: const Rect.fromLTWH(194, 0, 22, 39),
            type: type,
            state: state,
          ),
        ],
      );
      expect(layout.hasSeparatingFeature, separates, reason: '$type $state');
    }
    expect(
      const AppLandscapeLayout(viewport: Size(411, 891)).hasSeparatingFeature,
      isFalse,
    );
  });

  test(
    'portrait safe region can avoid a hinge without changing its default',
    () {
      const layout = AppLandscapeLayout(
        viewport: Size(720, 900),
        features: [
          ui.DisplayFeature(
            bounds: Rect.fromLTWH(350, 0, 20, 900),
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureHalfOpened,
          ),
        ],
      );
      expect(
        layout.safeRegion(const Size(720, 900)),
        const Rect.fromLTWH(0, 0, 720, 900),
      );
      expect(
        layout.safeRegion(const Size(720, 900), avoidInPortrait: true).right,
        lessThan(350),
      );
    },
  );

  testWidgets(
    'nested panes avoid the real hinge after header and side insets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1240, 790);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(1240, 790),
              displayFeatures: [
                ui.DisplayFeature(
                  bounds: Rect.fromLTWH(610, 0, 20, 790),
                  type: ui.DisplayFeatureType.hinge,
                  state: ui.DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(100, 80, 40, 60),
              child: AppLandscapePanes(
                primary: SizedBox.expand(),
                secondary: SizedBox.expand(),
                fallback: SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final primary = tester.getRect(
        find.byKey(const ValueKey('landscape-primary')),
      );
      final secondary = tester.getRect(
        find.byKey(const ValueKey('landscape-secondary')),
      );
      expect(primary.right, lessThan(610));
      expect(secondary.left, greaterThan(630));
      expect(primary.top, 96);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'hinge coordinates remain local after a header and horizontal inset',
    () {
      const layout = AppLandscapeLayout(
        viewport: Size(1240, 790),
        origin: Offset(100, 80),
        features: [
          ui.DisplayFeature(
            bounds: Rect.fromLTWH(610, 0, 20, 790),
            type: ui.DisplayFeatureType.hinge,
            state: ui.DisplayFeatureState.postureHalfOpened,
          ),
        ],
      );
      final panes = layout.panes(const Size(1100, 650))!;
      expect(panes.primary.right, lessThan(510));
      expect(panes.secondary.left, greaterThan(530));
      expect(panes.primary.height, 618);
    },
  );

  test(
    'landscape is based on window shape, including folded and split windows',
    () {
      expect(
        const AppLandscapeLayout(viewport: Size(790, 1240)).isLandscape,
        isFalse,
      );
      expect(
        const AppLandscapeLayout(viewport: Size(720, 720)).isLandscape,
        isFalse,
      );
      expect(
        const AppLandscapeLayout(viewport: Size(800, 720)).isLandscape,
        isTrue,
      );
      expect(
        const AppLandscapeLayout(viewport: Size(740, 400)).isLandscape,
        isTrue,
      );
    },
  );

  test('short keyboard space and large text use the single task area', () {
    const layout = AppLandscapeLayout(viewport: Size(740, 400));
    expect(layout.panes(const Size(740, 100)), isNull);
    expect(layout.panes(const Size(740, 300)), isNotNull);
    expect(
      const AppLandscapeLayout(
        viewport: Size(1240, 790),
        textScale: 2,
      ).panes(const Size(1240, 600)),
      isNull,
    );
  });

  test('both panes avoid the vertical folding region', () {
    const hinge = Rect.fromLTWH(390, 0, 20, 720);
    const layout = AppLandscapeLayout(
      viewport: Size(800, 720),
      features: [
        ui.DisplayFeature(
          bounds: hinge,
          type: ui.DisplayFeatureType.hinge,
          state: ui.DisplayFeatureState.postureHalfOpened,
        ),
      ],
    );
    final panes = layout.panes(const Size(800, 720))!;
    expect(panes.primary.overlaps(hinge), isFalse);
    expect(panes.secondary.overlaps(hinge), isFalse);
    expect(panes.primary.width, greaterThan(260));
    expect(panes.secondary.width, greaterThan(300));
  });
}
