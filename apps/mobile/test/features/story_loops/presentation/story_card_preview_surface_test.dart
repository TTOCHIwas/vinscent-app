// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_preview_surface.dart';

void main() {
  testWidgets('빈 카드 안내를 바꿔도 기존 카드 외형과 기본 placeholder는 유지된다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              const StoryCardPreviewSurface(
                key: Key('default'),
                previewUrl: null,
                width: 160,
              ),
              StoryCardPreviewSurface(
                key: const Key('empty'),
                previewUrl: null,
                width: 160,
                placeholderBuilder: (_) =>
                    const Center(child: Text('등록된 카드가 없어요')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.auto_awesome_mosaic_outlined), findsOneWidget);
    expect(find.text('등록된 카드가 없어요'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('default'))),
      const Size(160, 200),
    );
    expect(
      tester.getSize(find.byKey(const Key('empty'))),
      const Size(160, 200),
    );
    final decorations = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((widget) => widget.decoration)
        .whereType<BoxDecoration>()
        .where(
          (decoration) =>
              decoration.boxShadow == StoryCardPreviewSurface.shadows,
        )
        .toList();
    expect(decorations, hasLength(2));
    expect(decorations.first, decorations.last);
    expect(tester.takeException(), isNull);
  });
}
