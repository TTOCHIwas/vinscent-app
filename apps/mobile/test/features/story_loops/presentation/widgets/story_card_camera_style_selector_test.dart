import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_control_surface.dart';
import 'package:vinscent/features/story_loops/data/story_card_camera_effect.dart';
import 'package:vinscent/features/story_loops/data/story_card_film_look.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_camera_style_selector.dart';

void main() {
  testWidgets('필름과 캐릭터 효과를 서로 독립적으로 선택한다', (tester) async {
    var film = StoryCardFilmLook.original;
    var effect = StoryCardCameraEffect.none;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              body: StoryCardCameraStyleSelector(
                selectedFilmLook: film,
                selectedEffect: effect,
                isEffectLoading: false,
                onFilmLookChanged: (value) => setState(() => film = value),
                onEffectChanged: (value) => setState(() => effect = value),
              ),
            );
          },
        ),
      ),
    );

    expect(find.byType(AppControlSurface), findsOneWidget);
    expect(find.byType(AppGlassSurface), findsNWidgets(2));
    expect(find.byType(LiquidGlassLayer), findsNWidgets(2));
    final panelBefore = tester.getRect(find.byType(AppControlSurface));

    await tester.tap(find.text('온기'));
    await tester.pump();
    expect(film, StoryCardFilmLook.warmth);
    expect(effect, StoryCardCameraEffect.none);
    expect(tester.getRect(find.byType(AppControlSurface)), panelBefore);
    for (final button in tester.widgetList<InkWell>(find.byType(InkWell))) {
      expect(button.splashFactory, NoSplash.splashFactory);
      expect(
        tester.getSize(find.byWidget(button)).height,
        greaterThanOrEqualTo(48),
      );
    }

    await tester.tap(find.byKey(const ValueKey('story-card-style-effect-tab')));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('story-card-camera-effect-couple-character')),
    );
    await tester.pump();

    expect(film, StoryCardFilmLook.warmth);
    expect(effect, StoryCardCameraEffect.coupleCharacter);
  });
}
