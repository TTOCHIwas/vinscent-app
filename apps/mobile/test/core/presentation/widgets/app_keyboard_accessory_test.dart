// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_action_tone.dart';
import 'package:vinscent/core/presentation/widgets/app_keyboard_accessory.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/theme/app_colors.dart';

void main() {
  for (final presentation in AppKeyboardAccessoryPresentation.values) {
    testWidgets(
      'keyboard presentation $presentation retains count and save action',
      (tester) async {
        var presses = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppTextInputKeyboardAccessory(
                presentation: presentation,
                characterCount: 5,
                maxLength: 500,
                actionLabel: '저장',
                loadingLabel: '저장 중',
                enabled: true,
                isLoading: false,
                horizontalPadding: 20,
                onPressed: () => presses++,
              ),
            ),
          ),
        );
        expect(find.text('5 / 500'), findsOneWidget);
        expect(
          find.byType(AppGlassSurface),
          presentation == AppKeyboardAccessoryPresentation.glass
              ? findsOneWidget
              : findsNothing,
        );
        await tester.tap(find.text('저장'));
        expect(presses, 1);
      },
    );
  }

  testWidgets('hides the accessory while the keyboard is closed', (
    tester,
  ) async {
    await _pump(tester, keyboardInset: 0, isActive: true);

    expect(find.byKey(const Key('test-keyboard-accessory')), findsNothing);
  });

  testWidgets('hides the accessory while its input is inactive', (
    tester,
  ) async {
    await _pump(tester, keyboardInset: 300, isActive: false);

    expect(find.byKey(const Key('test-keyboard-accessory')), findsNothing);
  });

  testWidgets('places the accessory directly above the actual keyboard', (
    tester,
  ) async {
    await _pump(tester, keyboardInset: 300, isActive: true);

    final accessory = find.byKey(const Key('test-keyboard-accessory'));
    expect(accessory, findsOneWidget);
    expect(tester.getRect(accessory).bottom, 400);
  });

  testWidgets('reacts when the keyboard opens after the first layout', (
    tester,
  ) async {
    await _pump(tester, keyboardInset: 0, isActive: true);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    final accessory = find.byKey(const Key('test-keyboard-accessory'));
    expect(accessory, findsOneWidget);
    expect(tester.getRect(accessory).bottom, 400);
  });

  testWidgets('shows a reusable character count and text action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppTextInputKeyboardAccessory(
            characterCount: 12,
            maxLength: 300,
            characterCountKey: const Key('test-character-count'),
            actionKey: const Key('test-text-action'),
            actionLabel: '저장',
            loadingLabel: '저장 중',
            enabled: true,
            isLoading: false,
            horizontalPadding: 12,
            onPressed: () => pressed = true,
          ),
        ),
      ),
    );

    expect(find.text('12 / 300'), findsOneWidget);
    expect(find.text('저장'), findsOneWidget);

    await tester.tap(find.byKey(const Key('test-text-action')));

    expect(pressed, isTrue);
  });

  testWidgets('aligns the visible count and action to equal side margins', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppTextInputKeyboardAccessory(
            characterCount: 12,
            maxLength: 300,
            characterCountKey: const Key('test-character-count'),
            actionKey: const Key('test-text-action'),
            actionLabel: '저장',
            loadingLabel: '저장 중',
            enabled: true,
            isLoading: false,
            horizontalPadding: 12,
            onPressed: () {},
          ),
        ),
      ),
    );

    final countText = find.descendant(
      of: find.byKey(const Key('test-character-count')),
      matching: find.text('12 / 300'),
    );
    final actionText = find.descendant(
      of: find.byKey(const Key('test-text-action')),
      matching: find.byType(Text),
    );
    final surfaceWidth = tester.getSize(find.byType(Scaffold)).width;

    expect(
      tester.getRect(countText).left,
      closeTo(surfaceWidth - tester.getRect(actionText).right, 0.5),
    );
  });

  testWidgets('shows an optional icon action without changing text actions', (
    tester,
  ) async {
    var pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppTextInputKeyboardAccessory(
            characterCount: 12,
            maxLength: 300,
            actionKey: const Key('test-icon-action'),
            actionLabel: '물어보기',
            loadingLabel: '질문 보내는 중',
            actionIcon: const Icon(Icons.arrow_upward_rounded),
            actionTone: AppActionTone.brand,
            enabled: true,
            isLoading: false,
            horizontalPadding: 12,
            onPressed: () => pressed = true,
          ),
        ),
      ),
    );

    final action = find.byKey(const Key('test-icon-action'));
    expect(action, findsOneWidget);
    expect(
      find.descendant(
        of: action,
        matching: find.byIcon(Icons.arrow_upward_rounded),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('물어보기'), findsOneWidget);
    expect(find.text('물어보기'), findsNothing);
    final iconButton = tester.widget<IconButton>(
      find.descendant(of: action, matching: find.byType(IconButton)),
    );
    expect(
      iconButton.style?.backgroundColor?.resolve({}),
      AppColors.brandAction,
    );
    expect(
      iconButton.style?.overlayColor?.resolve({WidgetState.pressed}),
      AppColors.brandPressed,
    );

    await tester.tap(action);

    expect(pressed, isTrue);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required double keyboardInset,
  required bool isActive,
}) async {
  tester.view.physicalSize = const Size(400, 700);
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AppKeyboardAccessoryLayout(
          isActive: isActive,
          accessory: const SizedBox(
            key: Key('test-keyboard-accessory'),
            height: 52,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  await tester.pump();
}
