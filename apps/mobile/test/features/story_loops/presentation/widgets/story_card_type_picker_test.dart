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
        expect(find.text(type.displayName), findsOneWidget);
        expect(
          tester.getRect(find.text(type.displayName)).bottom,
          lessThan(
            tester
                .getTopLeft(
                  find.byKey(const ValueKey('wide-background-custom')),
                )
                .dy,
          ),
        );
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

  testWidgets('카드 외형은 프레임과 색상을 함께 표시하고 선택한 프레임에만 글래스를 쓴다', (tester) async {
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
    expect(find.byType(AppControlSurface), findsNothing);
    expect(find.byType(Divider), findsNothing);
    expect(
      tester
          .widgetList<StoryCardTypeIcon>(find.byType(StoryCardTypeIcon))
          .every((icon) => icon.outlined),
      isTrue,
    );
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

  testWidgets('필름과 카드 외형은 바깥 배경 없이 같은 글래스 선택 표시를 사용한다', (tester) async {
    StoryCardFilmLook? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.black,
          body: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              StoryCardFilmLookSelector(
                selectedLook: StoryCardFilmLook.original,
                onLookChanged: (value) => selected = value,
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
    expect(find.byType(AppControlSurface), findsNothing);
    expect(find.byType(AppGlassSurface), findsNWidgets(2));
    expect(
      tester.getSize(filmSurface).width,
      tester.getSize(appearanceSurface).width,
    );
    expect(tester.getSize(filmSurface).height, 56);
    await tester.tap(find.text(StoryCardFilmLook.values.last.label));
    expect(selected, StoryCardFilmLook.values.last);
  });

  testWidgets('사진 위에서 조정하는 필름 선택기는 글자 뒤에 어두운 바탕을 유지한다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoryCardFilmLookSelector(
            overPhoto: true,
            selectedLook: StoryCardFilmLook.original,
            onLookChanged: (_) {},
            keyPrefix: 'over-photo',
          ),
        ),
      ),
    );
    expect(find.byType(AppControlSurface), findsOneWidget);
    expect(find.byType(AppGlassSurface), findsOneWidget);
  });

  testWidgets('좁은 화면과 큰 글씨에서도 마지막 색상으로 스크롤하고 직접 선택 버튼을 유지한다', (tester) async {
    Color? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(2),
            highContrast: true,
          ),
          child: Scaffold(
            backgroundColor: Colors.black,
            body: SizedBox(
              width: 296,
              child: StoryCardAppearancePicker(
                selectedType: StoryCardType.polaroid,
                selectedBackgroundColor: storyCardBackgroundColorPalette.first,
                onTypeSelected: (_) {},
                onBackgroundColorSelected: (value) => selected = value,
                onCustomColorPressed: () {},
                typeKeyPrefix: 'narrow-frame',
                backgroundKeyPrefix: 'narrow-background',
              ),
            ),
          ),
        ),
      ),
    );
    final custom = find.byKey(const ValueKey('narrow-background-custom'));
    final before = tester.getRect(custom);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('narrow-background-color-7')));
    expect(selected, storyCardBackgroundColorPalette.last);
    expect(tester.getRect(custom), before);
    expect(tester.takeException(), isNull);
  });
}
