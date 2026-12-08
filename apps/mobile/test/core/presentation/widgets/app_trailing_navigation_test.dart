// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/core/presentation/widgets/app_page_header.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';

void main() {
  testWidgets(
    'floating back keeps route ownership and passes through other touches',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1240, 790);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var focusedBacks = 0;
      var memoryBacks = 0;
      var bodyPresses = 0;
      final router = GoRouter(
        initialLocation: '/ai/focused',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) => AppShell(
              location: state.uri.path,
              navigationShell: shell,
              child: shell,
            ),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/home',
                    builder: (_, _) => const Text('Home root'),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/calendar',
                    builder: (_, _) => const Text('Calendar root'),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/ai',
                    builder: (_, _) => const Text('AI root'),
                    routes: [
                      GoRoute(
                        path: 'focused',
                        builder: (context, state) => Column(
                          children: [
                            AppPageHeader(
                              title: '집중 질문',
                              onBackPressed: () {
                                focusedBacks++;
                                context.pop();
                              },
                            ),
                            Expanded(
                              child: Center(
                                child: TextButton(
                                  key: const Key('body-action'),
                                  onPressed: () => bodyPresses++,
                                  child: const Text('본문 동작'),
                                ),
                              ),
                            ),
                            TextButton(
                              key: const Key('dialog-action'),
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  content: const Text('대화상자'),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(dialogContext).pop(),
                                      child: const Text('닫기'),
                                    ),
                                  ],
                                ),
                              ),
                              child: const Text('모달 열기'),
                            ),
                          ],
                        ),
                      ),
                      GoRoute(
                        path: 'memories',
                        builder: (context, state) => Align(
                          alignment: Alignment.topCenter,
                          child: AppPageHeader(
                            title: '기억한 내용',
                            onBackPressed: () {
                              memoryBacks++;
                              context.pop();
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();
      final back = find.byTooltip('뒤로가기').hitTestable();
      expect(back, findsOneWidget);
      final dock = tester.getRect(find.byKey(const Key('shell-floating-dock')));
      expect(dock.top - tester.getRect(back).bottom, 12);
      await tester.tap(find.byKey(const Key('body-action')));
      expect(bodyPresses, 1);
      await tester.tap(find.byKey(const Key('dialog-action')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('뒤로가기').hitTestable(), findsNothing);
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('뒤로가기').hitTestable(), findsOneWidget);
      router.push('/ai/memories');
      await tester.pumpAndSettle();
      expect(find.byTooltip('뒤로가기').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('뒤로가기').hitTestable());
      await tester.pumpAndSettle();
      expect(memoryBacks, 1);
      expect(focusedBacks, 0);
      router.go('/calendar');
      await tester.pumpAndSettle();
      expect(find.byTooltip('뒤로가기').hitTestable(), findsNothing);
      router.go('/ai/focused');
      await tester.pumpAndSettle();
      expect(find.byTooltip('뒤로가기').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('뒤로가기').hitTestable());
      await tester.pumpAndSettle();
      expect(focusedBacks, 1);
      expect(find.text('AI root'), findsOneWidget);
      expect(find.byTooltip('뒤로가기').hitTestable(), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
