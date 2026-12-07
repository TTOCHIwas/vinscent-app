import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/navigation/app_presentation_anchor.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_bottom_sheet.dart';
import 'package:vinscent/core/presentation/widgets/app_confirmation_dialog.dart';

void main() {
  testWidgets(
    'nested portrait-sized pane still uses its landscape window anchor',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Offset? observed;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              displayFeatures: [
                const ui.DisplayFeature(
                  bounds: Rect.fromLTWH(610, 0, 20, 790),
                  type: ui.DisplayFeatureType.hinge,
                  state: ui.DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: AppPresentationAnchorScope(child: child!),
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(size: const Size(600, 790), displayFeatures: []),
                child: Builder(
                  builder: (paneContext) => Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: const Key('nested'),
                      onPressed: () =>
                          observed = appPresentationAnchor(paneContext),
                      child: const Text('열기'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('nested')));
      expect(observed, isNotNull);
      expect(observed!.dx, greaterThan(630));
      expect(tester.takeException(), isNull);
    },
  );

  for (final confirmation in [false, true]) {
    testWidgets(
      'right pane opens the ${confirmation ? 'confirmation' : 'sheet'} on the same side',
      (tester) async {
        tester.view.physicalSize = const Size(1240, 790);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                displayFeatures: [
                  const ui.DisplayFeature(
                    bounds: Rect.fromLTWH(610, 0, 20, 790),
                    type: ui.DisplayFeatureType.hinge,
                    state: ui.DisplayFeatureState.postureHalfOpened,
                  ),
                ],
              ),
              child: AppPresentationAnchorScope(child: child!),
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('trigger'),
                    onPressed: () {
                      if (confirmation) {
                        showAppConfirmationDialog(
                          context: context,
                          title: '확인',
                          confirmLabel: '완료',
                        );
                      } else {
                        showAppGlassBottomSheet<void>(
                          context: context,
                          builder: (_) =>
                              const SizedBox(key: Key('sheet'), height: 120),
                        );
                      }
                    },
                    child: const Text('열기'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const Key('trigger')));
        await tester.pumpAndSettle();
        final target = confirmation
            ? find.byType(AppConfirmationDialog)
            : find.byKey(const Key('sheet'));
        expect(tester.getRect(target).left, greaterThanOrEqualTo(630));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
