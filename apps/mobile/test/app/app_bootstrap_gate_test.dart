import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/app/app_bootstrap_gate.dart';
import 'package:vinscent/core/presentation/widgets/app_launch_logo.dart';

void main() {
  testWidgets(
    'keeps the intro clock when startup advances to account loading',
    (tester) async {
      final initialization = Completer<void>();
      await tester.pumpWidget(
        AppBootstrapGate(
          initialize: () => initialization.future,
          child: const MaterialApp(
            home: Scaffold(body: Center(child: AppLaunchLogo())),
          ),
        ),
      );
      final clock = tester
          .widget<AppLaunchTimeline>(find.byType(AppLaunchTimeline))
          .clock;
      initialization.complete();
      await tester.pump();
      await tester.pump();
      expect(
        tester.widget<AppLaunchTimeline>(find.byType(AppLaunchTimeline)).clock,
        same(clock),
      );
      expect(find.byType(AppLaunchLogo), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(clock.isRunning, isFalse);
    },
  );

  testWidgets('opens the app as soon as initialization succeeds', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppBootstrapGate(
        initialize: () async {},
        child: const MaterialApp(home: Text('ready')),
      ),
    );
    await tester.pump();
    expect(find.text('ready'), findsOneWidget);
    expect(find.byType(AppLaunchLogo), findsNothing);
  });

  testWidgets('shows a stable loading surface until initialization completes', (
    tester,
  ) async {
    final initialization = Completer<void>();

    await tester.pumpWidget(
      AppBootstrapGate(
        initialize: () => initialization.future,
        child: const MaterialApp(home: Text('ready')),
      ),
    );

    expect(find.byType(AppLaunchLogo), findsOneWidget);
    expect(find.text('ready'), findsNothing);

    initialization.complete();
    await tester.pumpAndSettle();

    expect(find.byType(AppLaunchLogo), findsNothing);
    expect(find.text('ready'), findsOneWidget);
  });

  testWidgets('offers a retry without exposing bootstrap errors', (
    tester,
  ) async {
    final retryInitialization = Completer<void>();
    var attempts = 0;

    await tester.pumpWidget(
      AppBootstrapGate(
        initialize: () {
          attempts += 1;
          if (attempts == 1) {
            return Future<void>.error(StateError('firebase secret detail'));
          }
          return retryInitialization.future;
        },
        child: const MaterialApp(home: Text('ready')),
      ),
    );
    await tester.pump();

    expect(find.text('앱을 시작하지 못했어요'), findsOneWidget);
    expect(find.text('firebase secret detail'), findsNothing);

    await tester.tap(find.text('다시 시도'));
    await tester.pump();

    expect(attempts, 2);
    expect(find.byType(AppLaunchLogo), findsOneWidget);

    retryInitialization.complete();
    await tester.pumpAndSettle();

    expect(find.text('ready'), findsOneWidget);
  });
}
