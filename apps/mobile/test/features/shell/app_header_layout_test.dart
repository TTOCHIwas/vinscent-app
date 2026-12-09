// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_header.dart';

import '../../support/couple_fixtures.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('좁은 홈 헤더는 일수와 두 버튼의 터치 영역을 보존한다: $scale', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 780);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var library = 0;
      var settings = 0;
      final today = DateTime(2026, 12, 8);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            coupleControllerProvider.overrideWithBuild(
              (ref, notifier) async => activeCouple(
                relationshipStartDate: today.subtract(
                  const Duration(days: 364),
                ),
                currentDate: today,
              ),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: AppHeader(
                height: 56,
                showRelationshipDayCount: true,
                onRecordingLibraryPressed: () => library++,
                onSettingsPressed: () => settings++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final counter = tester.getRect(find.text('D+365'));
      final libraryButton = find.byKey(
        const Key('app-header-recording-library'),
      );
      final settingsButton = find.byKey(const Key('app-header-settings'));
      expect(
        counter.right,
        lessThanOrEqualTo(tester.getRect(libraryButton).left),
      );
      expect(tester.getSize(libraryButton), const Size.square(48));
      expect(tester.getSize(settingsButton), const Size.square(48));
      await tester.tap(libraryButton);
      await tester.tap(settingsButton);
      expect(library, 1);
      expect(settings, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
