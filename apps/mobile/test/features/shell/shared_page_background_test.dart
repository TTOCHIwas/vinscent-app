import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/shell/presentation/app_navigation_shell_route.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';

void main() {
  testWidgets('공통 탭의 투명 콘텐츠 뒤에는 검정 배리어가 비치지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(891, 411);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        buildAppNavigationShellRoute(
          observeAttention: false,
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
          routes: [],
        ),
      ],
    );
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (_, child) =>
              RepaintBoundary(key: boundaryKey, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    try {
      for (final path in ['/home', '/calendar', '/ai']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AppShell),
            matching: find.byType(AnimatedModalBarrier),
          ),
          findsNothing,
          reason: path,
        );
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final rgba = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          try {
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final offset = (200 * image.width + 200) * 4;
            return [for (var i = 0; i < 4; i++) data.getUint8(offset + i)];
          } finally {
            image.dispose();
          }
        });
        expect(rgba, [255, 255, 255, 255], reason: path);
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
    }
  });
}
