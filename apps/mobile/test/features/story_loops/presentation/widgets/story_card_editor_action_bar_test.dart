import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:vinscent/core/presentation/widgets/app_control_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/features/story_loops/application/story_card_editor_session.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_editor_action_bar.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_type_icon.dart';

void main() {
  testWidgets('선택한 편집 도구 사이로 글래스 표면 하나를 이동한다', (tester) async {
    var frameSelected = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) => StoryCardEditorActionBar(
                interactionMode: StoryCardEditorTool.none,
                cardType: StoryCardType.fullBleed,
                isFilmSelected: !frameSelected,
                isCardTypeSelected: frameSelected,
                onAddTextPressed: () {},
                onDrawingModePressed: () {},
                onFilmPressed: () => setState(() => frameSelected = false),
                onCardTypePressed: () => setState(() => frameSelected = true),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final indicator = find.byKey(
      const ValueKey('app-glass-selection-indicator'),
    );
    final frame = find.byKey(const ValueKey('story-card-type-tool'));
    final start = tester.getRect(indicator);
    expect(find.byType(AppControlSurface), findsOneWidget);
    expect(find.byType(AppGlassSurface), findsOneWidget);
    expect(tester.getRect(find.byType(LiquidGlassLayer)), start);
    expect(start.size, const Size.square(48));
    await tester.tap(frame);
    await tester.pump();
    expect(tester.getRect(indicator), start);
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getRect(indicator).left, greaterThan(start.left));
    expect(
      tester.getRect(indicator).left,
      lessThan(tester.getRect(frame).left),
    );
    expect(tester.getRect(indicator).size, start.size);
    await tester.pumpAndSettle();
    expect(tester.getRect(indicator), tester.getRect(frame));
    expect(find.byType(LiquidGlassLayer), findsOneWidget);
  });

  testWidgets('필름 도구가 사라져도 프레임 선택 위치와 터치 영역을 유지한다', (tester) async {
    var hasFilm = true;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return StoryCardEditorActionBar(
                  interactionMode: StoryCardEditorTool.none,
                  cardType: StoryCardType.polaroid,
                  isCardTypeSelected: true,
                  onAddTextPressed: () {},
                  onDrawingModePressed: () {},
                  onFilmPressed: hasFilm ? () {} : null,
                  onCardTypePressed: () {},
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    rebuild(() => hasFilm = false);
    await tester.pumpAndSettle();
    final indicator = find.byKey(
      const ValueKey('app-glass-selection-indicator'),
    );
    expect(
      tester.getRect(indicator),
      tester.getRect(find.byKey(const ValueKey('story-card-type-tool'))),
    );
    expect(tester.getSize(indicator), const Size.square(48));
    expect(find.byKey(const ValueKey('story-card-film-tool')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('편집 도구는 가로로 모으고 현재 프레임 아이콘을 표시한다', (tester) async {
    var typePresses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StoryCardEditorActionBar(
              interactionMode: StoryCardEditorTool.none,
              cardType: StoryCardType.fourCutStrip,
              onAddTextPressed: () {},
              onDrawingModePressed: () {},
              onFilmPressed: () {},
              onCardTypePressed: () => typePresses += 1,
            ),
          ),
        ),
      ),
    );

    final filmCenter = tester.getCenter(
      find.byKey(const ValueKey('story-card-film-tool')),
    );
    final typeTool = find.byKey(const ValueKey('story-card-type-tool'));
    final typeCenter = tester.getCenter(typeTool);
    final icon = tester.widget<StoryCardTypeIcon>(
      find.descendant(of: typeTool, matching: find.byType(StoryCardTypeIcon)),
    );

    expect(filmCenter.dx, lessThan(typeCenter.dx));
    expect(filmCenter.dy, typeCenter.dy);
    expect(icon.type, StoryCardType.fourCutStrip);
    expect(icon.outlined, isTrue);
    expect(icon.size, 24);
    expect(find.byIcon(LucideIcons.type), findsOneWidget);
    expect(find.byIcon(LucideIcons.brush), findsOneWidget);
    expect(find.byKey(const ValueKey('story-card-caption-tool')), findsNothing);

    await tester.tap(typeTool);
    expect(typePresses, 1);
  });

  testWidgets('사진이 있을 때만 필름 도구를 노출한다', (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StoryCardEditorActionBar(
              interactionMode: StoryCardEditorTool.none,
              cardType: StoryCardType.fullBleed,
              onAddTextPressed: () {},
              onDrawingModePressed: () {},
              onFilmPressed: () => presses += 1,
              onCardTypePressed: () {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('story-card-film-tool')));

    expect(presses, 1);
  });
}
