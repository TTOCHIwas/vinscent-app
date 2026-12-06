import 'dart:io';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/app/router.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';

import '../test/support/controlled_image_client.dart';
import '../test/support/navigation_motion_test_app.dart';

class _ImageOverrides extends HttpOverrides {
  _ImageOverrides(this.client);
  final HttpClient client;
  @override
  HttpClient createHttpClient(SecurityContext? context) => client;
}

class _ImageClient extends ControlledImageClient {
  _ImageClient(super.response, this.transport);
  final HttpClient transport;
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) =>
      transport.openUrl(method, url);
  @override
  Future<HttpClientRequest> getUrl(Uri url) =>
      url.host == 'motion.invalid' ? super.getUrl(url) : transport.getUrl(url);
  @override
  void close({bool force = false}) => transport.close(force: force);
  @override
  set autoUncompress(bool value) {}
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('카드와 캘린더 전환 성능', (tester) async {
    final bytes = (await tester.runAsync(testImageBytes))!;
    final previous = HttpOverrides.current;
    HttpOverrides.global = _ImageOverrides(
      _ImageClient(Future.value(ImageBytesResponse(bytes)), HttpClient()),
    );
    addTearDown(() => HttpOverrides.global = previous);
    await tester.runAsync(AppGlassSurface.precache);
    await tester.pumpWidget(navigationMotionTestApp(withCards: true));
    await tester.pumpAndSettle();
    binding.reportData ??= {};
    binding.reportData!['environment'] = {
      'shaderFilters': ui.ImageFilter.isShaderFilterSupported,
      'pixelRatio': tester.view.devicePixelRatio,
      'physicalWidth': tester.view.physicalSize.width,
      'physicalHeight': tester.view.physicalSize.height,
      'captureBeforeMeasurement': false,
    };
    Future<void> settle() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 550)),
      );
      await tester.pumpAndSettle();
    }

    Future<void> cardCycle() async {
      await tester.tap(find.byKey(const Key('home-story-card-card-1')));
      await settle();
      expect(find.byKey(const Key('story-card-stack-overlay')), findsOneWidget);
      await tester.tap(find.byKey(const Key('story-card-stack-close')));
      await settle();
      expect(find.byKey(const Key('story-card-stack-overlay')), findsNothing);
    }

    await cardCycle();
    await binding.watchPerformance(() async {
      for (var i = 0; i < 4; i++) {
        await cardCycle();
      }
    }, reportKey: 'card_open_close');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationMotionTestApp)),
    );
    container.read(appRouterProvider).go('/calendar');
    await settle();
    Future<void> monthCycle() async {
      await tester.tap(find.byKey(const Key('calendar-previous-month')));
      await settle();
      await tester.tap(find.byKey(const Key('calendar-next-month')));
      await settle();
    }

    await monthCycle();
    await binding.watchPerformance(() async {
      for (var i = 0; i < 4; i++) {
        await monthCycle();
      }
    }, reportKey: 'calendar_month');
    final scroll = find.byKey(const Key('calendar-scroll-view'));
    Future<void> viewportCycle() async {
      await tester.dragFrom(
        tester.getTopLeft(scroll) + const Offset(250, 150),
        const Offset(0, 230),
      );
      await settle();
      await tester.dragFrom(
        tester.getTopLeft(scroll) + const Offset(250, 150),
        const Offset(0, -230),
      );
      await settle();
    }

    await viewportCycle();
    await binding.watchPerformance(() async {
      for (var i = 0; i < 4; i++) {
        await viewportCycle();
      }
    }, reportKey: 'calendar_viewport');
    if (const bool.fromEnvironment('MOTION_CAPTURE')) {
      await binding.convertFlutterSurfaceToImage();
      await settle();
      await binding.takeScreenshot('calendar-standard');
      await tester.tap(find.text('6').first);
      await settle();
      await binding.takeScreenshot('calendar-weekly');
      container.read(appRouterProvider).go('/home');
      await settle();
      await tester.tap(find.byKey(const Key('home-story-card-card-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await binding.takeScreenshot('card-opening');
      await settle();
      await binding.takeScreenshot('card-detail');
      final gesture = await tester.startGesture(const Offset(200, 200));
      await gesture.moveBy(const Offset(0, 180));
      await tester.pump();
      await binding.takeScreenshot('card-drag');
      await gesture.cancel();
      await settle();
      expect(find.byKey(const Key('story-card-stack-overlay')), findsOneWidget);
      await tester.tap(find.byKey(const Key('story-card-stack-close')));
      await settle();
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
