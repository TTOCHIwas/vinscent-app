import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/home/presentation/widgets/home_stage_layout.dart';
import 'package:vinscent/features/home/presentation/widgets/home_hanging_story_cards.dart';

void main() {
  for (final size in [const Size(828, 301), const Size(348, 600)]) {
    testWidgets('일반 질문은 장면 높이에 포함해 불필요한 홈 스크롤을 만들지 않는다: $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox.fromSize(
                size: size,
                child: _stage(
                  question: const SizedBox(width: 150, height: 110),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(const Key('home-stage-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(tester.takeException(), isNull);
    });
  }
  for (final scenario in [
    (const Size(1240, 790), const Rect.fromLTWH(610, 0, 20, 790)),
    (const Size(720, 900), const Rect.fromLTWH(350, 0, 20, 900)),
    (const Size(1240, 790), const Rect.fromLTWH(0, 380, 1240, 20)),
  ]) {
    testWidgets('공유 공간은 헤더 원점과 경첩을 함께 고려한다: $scenario', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = scenario.$1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              displayFeatures: [
                ui.DisplayFeature(
                  bounds: scenario.$2,
                  type: ui.DisplayFeatureType.hinge,
                  state: ui.DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.fromLTRB(24, 80, 20, 30),
              child: _stage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scene = tester.getRect(find.byKey(const Key('scene')));
      expect(scene.overlaps(scenario.$2), isFalse);
      expect(scene.width, greaterThan(188));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('긴 질문은 잘리지 않고 공유 공간까지 스크롤해 조작할 수 있다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 500);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: _stage(
            question: Text(
              '서로에게 남기고 싶은 이야기를 천천히 함께 이야기해 주세요. ' * 8,
              key: const Key('long-question'),
              style: const TextStyle(fontSize: 28),
            ),
            scene: GestureDetector(
              onTap: () => taps++,
              child: const ColoredBox(key: Key('scene'), color: Colors.white),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scene = find.byKey(const Key('scene'));
    final text = tester.getRect(find.byKey(const Key('long-question')));
    final sceneRect = tester.getRect(scene);
    expect(text.bottom, lessThan(sceneRect.top + sceneRect.height * .2675));
    await tester.ensureVisible(scene);
    await tester.tap(scene);
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}

Widget _stage({Widget? question, Widget? scene}) => HomeStageLayout(
  clothesline: const HomeStoryClothesline(),
  scene: scene ?? const ColoredBox(key: Key('scene'), color: Colors.white),
  question: question ?? const Text('오늘 가장 고마웠던 순간은?'),
  cardsBuilder: (_, layout) => HomeHangingStoryCards(
    size: HomeHangingStoryCardSize.standard,
    homeLayout: layout,
    leftCardBuilder: (_, width) => SizedBox(width: width, height: width / .8),
    rightCardBuilder: (_, width) => SizedBox(width: width, height: width / .8),
  ),
);
