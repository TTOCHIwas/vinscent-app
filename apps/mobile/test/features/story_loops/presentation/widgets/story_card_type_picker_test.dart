import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_control_surface.dart';
import 'package:vinscent/features/story_loops/data/story_card_appearance.dart';
import 'package:vinscent/features/story_loops/data/story_card_film_look.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_appearance_picker.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_film_look_selector.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_picker_surface.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_type_icon.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_type_picker.dart';

void main() {
  for (final width in [320.0, 390.0, 840.0]) {
    testWidgets('폭 $width 화면에서 패널의 좌우와 하단 실제 여백이 같다', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 800),
              padding: const EdgeInsets.only(top: 24, bottom: 34),
              viewPadding: const EdgeInsets.only(top: 24, bottom: 34),
            ),
            child: Scaffold(
              body: Stack(
                children: [
                  StoryCardBottomPanel(
                    child: StoryCardAppearancePicker(
                      selectedType: StoryCardType.polaroid,
                      selectedBackgroundColor:
                          storyCardBackgroundColorPalette.first,
                      onTypeSelected: (_) {},
                      onBackgroundColorSelected: (_) {},
                      onCustomColorPressed: () {},
                      typeKeyPrefix: 'wide-frame',
                      backgroundKeyPrefix: 'wide-background',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final rect = tester.getRect(
        find.byKey(const ValueKey('story-card-appearance-picker-surface')),
      );
      if (width > 800) {
        expect(rect.width, lessThanOrEqualTo(300));
        expect(rect.left, greaterThan(width / 2));
        expect(rect.bottom, lessThanOrEqualTo(800 - 34));
      } else {
        expect(rect.left, storyCardPanelMargin);
        expect(width - rect.right, storyCardPanelMargin);
        expect(800 - rect.bottom, storyCardPanelMargin);
        expect(rect.width, width - 2 * storyCardPanelMargin);
      }
      expect(
        tester
            .getBottomRight(
              find.byKey(const ValueKey('wide-background-custom')),
            )
            .dy,
        lessThanOrEqualTo(800 - 34),
      );
      expect(find.text('배경'), findsNothing);
      for (final type in StoryCardType.editorOrder) {
        expect(find.text(type.displayName), findsNothing);
      }
    });
  }

  testWidgets('카드 유형 아이콘은 실제 카드 외곽 비율을 유지한다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(
          children: [
            StoryCardTypeIcon(
              key: ValueKey('full-bleed-icon'),
              type: StoryCardType.fullBleed,
              size: 50,
            ),
            StoryCardTypeIcon(
              key: ValueKey('strip-icon'),
              type: StoryCardType.fourCutStrip,
              size: 50,
            ),
          ],
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const ValueKey('full-bleed-icon'))).aspectRatio,
      closeTo(4 / 5, 0.001),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('strip-icon'))).aspectRatio,
      closeTo(StoryCardType.fourCutStrip.canvasAspectRatio, 0.001),
    );
  });

  testWidgets('카드 유형은 설명 없이 아이콘과 접근성 이름으로 선택한다', (tester) async {
    StoryCardType? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: StoryCardTypePicker(
            selectedType: StoryCardType.fullBleed,
            keyPrefix: 'test-card-type',
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.byType(StoryCardTypeIcon), findsNWidgets(4));
    expect(
      tester
          .widgetList<StoryCardTypeIcon>(find.byType(StoryCardTypeIcon))
          .map((icon) => icon.color)
          .toSet(),
      {Colors.white},
    );
    for (final type in StoryCardType.editorOrder) {
      expect(find.text(type.displayName), findsNothing);
      expect(find.byTooltip(type.displayName), findsOneWidget);
    }

    await tester.tap(
      find.byKey(const ValueKey('test-card-type-four-cut-strip')),
    );
    expect(selected, StoryCardType.fourCutStrip);
  });

  testWidgets('카드 유형 아이콘은 한 색과 최소 라운드만 사용한다', (tester) async {
    const iconColor = Color(0xFFE8E8E8);
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: StoryCardType.editorOrder
              .map(
                (type) =>
                    StoryCardTypeIcon(type: type, size: 40, color: iconColor),
              )
              .toList(growable: false),
        ),
      ),
    );

    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<StoryCardTypeIconPainter>()
        .toList(growable: false);
    expect(painters, hasLength(StoryCardType.editorOrder.length));
    for (final painter in painters) {
      expect(painter.color, iconColor);
      expect(painter.fillColor, iconColor);
      expect(painter.cornerRadius, lessThanOrEqualTo(1));
    }
  });

  testWidgets('카드 외형 선택기는 유형과 배경색을 한 표면에서 선택한다', (tester) async {
    StoryCardType? selectedType;
    Color? selectedColor;
    var customPressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: StoryCardAppearancePicker(
            selectedType: StoryCardType.fullBleed,
            selectedBackgroundColor: storyCardBackgroundColorPalette.first,
            typeKeyPrefix: 'appearance-type',
            backgroundKeyPrefix: 'appearance-background',
            onTypeSelected: (value) => selectedType = value,
            onBackgroundColorSelected: (value) => selectedColor = value,
            onCustomColorPressed: () => customPressed = true,
          ),
        ),
      ),
    );

    expect(find.text('배경'), findsNothing);
    expect(find.byType(StoryCardTypeIcon), findsNWidgets(4));
    final surface = tester.widget<AppControlSurface>(
      find.byKey(const ValueKey('story-card-appearance-picker-surface')),
    );
    expect(surface.cornerRadius, storyCardPickerCornerRadius);
    final glass = tester.widgetList<AppGlassSurface>(
      find.byType(AppGlassSurface),
    );
    expect(glass, hasLength(1));
    expect(
      glass.every(
        (surface) =>
            surface.brightness == Brightness.dark &&
            surface.key == const ValueKey('app-glass-selection-indicator'),
      ),
      isTrue,
    );
    expect(find.byType(LiquidGlassLayer), findsOneWidget);
    expect(
      find.byKey(const ValueKey('appearance-background-custom')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('appearance-type-four-cut-grid')),
    );
    expect(selectedType, StoryCardType.fourCutGrid);

    await tester.tap(
      find.byKey(const ValueKey('appearance-background-color-2')),
    );
    expect(selectedColor, storyCardBackgroundColorPalette[2]);

    await tester.tap(
      find.byKey(const ValueKey('appearance-background-custom')),
    );
    expect(customPressed, isTrue);
  });

  testWidgets('필터와 카드 외형 선택기는 같은 선택기 표면 규칙을 사용한다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              StoryCardFilmLookSelector(
                selectedLook: StoryCardFilmLook.original,
                onLookChanged: (_) {},
                keyPrefix: 'shared-film-picker',
              ),
              const SizedBox(height: 16),
              StoryCardAppearancePicker(
                selectedType: StoryCardType.fullBleed,
                selectedBackgroundColor: storyCardBackgroundColorPalette.first,
                onTypeSelected: (_) {},
                onBackgroundColorSelected: (_) {},
                onCustomColorPressed: () {},
                typeKeyPrefix: 'shared-type-picker',
                backgroundKeyPrefix: 'shared-background-picker',
              ),
            ],
          ),
        ),
      ),
    );

    final filmSurface = find.byKey(
      const ValueKey('story-card-film-picker-surface'),
    );
    final appearanceSurface = find.byKey(
      const ValueKey('story-card-appearance-picker-surface'),
    );
    final filmBase = tester.widget<AppControlSurface>(filmSurface);
    final appearanceBase = tester.widget<AppControlSurface>(appearanceSurface);
    expect(filmBase.cornerRadius, appearanceBase.cornerRadius);
    expect(find.byType(AppGlassSurface), findsNWidgets(2));
    expect(
      tester.getSize(filmSurface).width,
      tester.getSize(appearanceSurface).width,
    );
    expect(tester.getSize(filmSurface).height, 68);
    expect(tester.widget<Text>(find.text('원본')).style?.fontSize, 11);
  });
}
