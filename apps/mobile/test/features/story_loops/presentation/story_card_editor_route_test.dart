// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/features/story_loops/presentation/story_card_editor_route.dart';

void main() {
  for (final location in [
    storyCardEditorLocation,
    storyCardEditorSwipeRightLocation,
  ]) {
    testWidgets('$location 진입과 복귀가 같은 왼쪽 화면 관계를 유지한다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => context.push(location),
                  child: const Text('열기'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: storyCardEditorLocation,
            pageBuilder: (context, state) => buildStoryCardEditorPage(
              key: state.pageKey,
              uri: state.uri,
              child: Scaffold(
                key: const Key('editor'),
                body: Center(
                  child: TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('닫기'),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('열기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(find.byKey(const Key('editor'))).dx,
        lessThan(0),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const Key('editor'))).dx,
        closeTo(0, 1),
      );
      expect(
        Directionality.of(tester.element(find.text('닫기'))),
        TextDirection.ltr,
      );
      await tester.tap(find.text('닫기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.getTopLeft(find.byKey(const Key('editor'))).dx,
        lessThan(0),
      );
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/home');
    });
  }
}
