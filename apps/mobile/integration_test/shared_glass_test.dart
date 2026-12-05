import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_alert_dialog.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_bottom_sheet.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_hsv_color_picker_sheet.dart';
import 'package:vinscent/core/theme/app_theme.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_quick_event_glass.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';
import 'package:vinscent/features/story_loops/application/story_card_editor_session.dart';
import 'package:vinscent/features/story_loops/data/story_card_type.dart';
import 'package:vinscent/features/story_loops/presentation/widgets/story_card_editor_action_bar.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('GPU 공통 재질은 독·선택·입력·시트·모달에서 동작한다', (tester) async {
    expect(ImageFilter.isShaderFilterSupported, isTrue);
    await tester.runAsync(AppGlassSurface.precache);
    var selected = StoryCardEditorTool.text;
    var openedHome = false;
    final input = TextEditingController();
    addTearDown(input.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            bottomNavigationBar: AppBottomBar(
              height: 90,
              currentLocation: '/calendar',
              onHomePressed: () => openedHome = true,
              onCalendarPressed: () {},
              onAiPressed: () {},
            ),
            body: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF9CC2D4),
                        Color(0xFFC4A678),
                        Color(0xFF304F48),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      StatefulBuilder(
                        builder: (context, update) => StoryCardEditorActionBar(
                          interactionMode: selected,
                          cardType: StoryCardType.fullBleed,
                          onAddTextPressed: () =>
                              update(() => selected = StoryCardEditorTool.text),
                          onDrawingModePressed: () => update(
                            () => selected = StoryCardEditorTool.drawing,
                          ),
                          onCardTypePressed: () =>
                              update(() => selected = StoryCardEditorTool.none),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: CalendarQuickEventGlass(
                          child: TextField(
                            key: const Key('gpu-quick-input'),
                            controller: input,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => showAppGlassBottomSheet<void>(
                          context: context,
                          builder: (_) => const SizedBox(
                            height: 260,
                            child: Center(child: Text('시트 검증')),
                          ),
                        ),
                        child: const Text('시트'),
                      ),
                      TextButton(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (context) => AppGlassAlertDialog(
                            title: const Text('모달 검증'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('닫기'),
                              ),
                            ],
                          ),
                        ),
                        child: const Text('모달'),
                      ),
                      TextButton(
                        onPressed: () => showAppHsvColorPickerSheet(
                          context: context,
                          initialColor: Colors.blue,
                        ),
                        child: const Text('색상'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppGlassSurface), findsNWidgets(3));
    await tester.tap(find.byTooltip('그리기'));
    await tester.pumpAndSettle();
    expect(selected, StoryCardEditorTool.drawing);
    await tester.enterText(
      find.byKey(const Key('gpu-quick-input')),
      '오전 7시 조깅',
    );
    await tester.pumpAndSettle();
    expect(input.text, '오전 7시 조깅');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('시트'));
    await tester.pumpAndSettle();
    expect(find.text('시트 검증'), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('모달'));
    await tester.pumpAndSettle();
    expect(find.text('모달 검증'), findsOneWidget);
    await tester.tap(find.text('닫기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('색상'));
    await tester.pumpAndSettle();
    expect(find.byType(AppHsvColorPickerSheet), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('app-hsv-color-picker-cancel')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.home_rounded));
    expect(openedHome, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
