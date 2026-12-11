import 'dart:typed_data';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('GPU 독은 페이지 진입과 탭 전환 뒤에도 보인다', (tester) async {
    expect(ui.ImageFilter.isShaderFilterSupported, isTrue);
    await tester.runAsync(AppGlassSurface.precache);
    final router = GoRouter(
      initialLocation: '/start',
      routes: [
        GoRoute(path: '/start', builder: (_, _) => const Scaffold()),
        StatefulShellRoute.indexedStack(
          pageBuilder: (_, state, shell) => CupertinoPage<void>(
            key: state.pageKey,
            child: AppShell(
              location: state.uri.path,
              navigationShell: shell,
              child: shell,
            ),
          ),
          branches: [
            for (final path in ['/home', '/calendar', '/ai'])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, _) => const SizedBox.expand(),
                  ),
                ],
              ),
          ],
        ),
        GoRoute(
          path: '/monthly',
          builder: (_, _) =>
              const AppShell(location: '/monthly', child: SizedBox.expand()),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.view.physicalSize.width,
      greaterThan(tester.view.physicalSize.height),
    );
    await binding.convertFlutterSurfaceToImage();
    router.push<void>('/home');
    await tester.pump();
    await tester.pumpAndSettle();
    await _expectVisibleDock(tester, binding, 'home-entered');
    for (final (icon, name, location) in [
      (Icons.calendar_today_rounded, 'calendar', '/calendar'),
      (Icons.auto_awesome_rounded, 'ai', '/ai'),
      (Icons.home_rounded, 'home-returned', '/home'),
    ]) {
      await tester.tap(find.byIcon(icon));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, location);
      await _expectVisibleDock(tester, binding, name);
    }
    final monthly = router.push<void>('/monthly');
    await tester.pump();
    await tester.pumpAndSettle();
    await _expectVisibleDock(tester, binding, 'monthly');
    router.pop();
    await tester.pumpAndSettle();
    await monthly;
    await _expectVisibleDock(tester, binding, 'monthly-returned');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _expectVisibleDock(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 700)),
  );
  await tester.pumpAndSettle();
  final bytes = await binding.takeScreenshot('gpu-dock-$name');
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
  final image = (await codec.getNextFrame()).image;
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    for (final icon in [
      Icons.home_rounded,
      Icons.calendar_today_rounded,
      Icons.auto_awesome_rounded,
    ]) {
      final rect = tester.getRect(find.byIcon(icon));
      final dpr = tester.view.devicePixelRatio;
      var foreground = 0;
      for (
        var y = (rect.top * dpr).ceil();
        y < (rect.bottom * dpr).floor();
        y++
      ) {
        for (
          var x = (rect.left * dpr).ceil();
          x < (rect.right * dpr).floor();
          x++
        ) {
          final pixel = (y * image.width + x) * 4;
          if (data.getUint8(pixel) < 220 &&
              data.getUint8(pixel + 1) < 220 &&
              data.getUint8(pixel + 2) < 220) {
            foreground++;
          }
        }
      }
      expect(
        foreground,
        greaterThan(10),
        reason: '$name: ${icon.codePoint} 아이콘이 실제 픽셀에 보여야 한다',
      );
    }
  } finally {
    image.dispose();
    codec.dispose();
  }
}
