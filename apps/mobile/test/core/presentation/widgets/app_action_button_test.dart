// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/widgets/app_action_button.dart';
import 'package:vinscent/core/presentation/widgets/app_action_tone.dart';
import 'package:vinscent/core/theme/app_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Pretendard',
    )..addFont(rootBundle.load('assets/fonts/Pretendard-Regular.otf'))).load();
  });

  for (final withTrailing in [false, true]) {
    testWidgets(
      'keeps the full label at large text sizes, trailing: $withTrailing',
      (tester) async {
        var presses = 0;
        for (final scale in [1.0, 2.0]) {
          var loading = false;
          late StateSetter setButtonState;
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'Pretendard'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 272,
                    child: StatefulBuilder(
                      builder: (context, setState) {
                        setButtonState = setState;
                        return AppActionButton(
                          label: 'AI 학습 시작하기',
                          enabled: true,
                          isLoading: loading,
                          cornerRadius: 28,
                          trailing: withTrailing
                              ? const Icon(Icons.arrow_forward_rounded)
                              : null,
                          onPressed: () => presses++,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final label = find.text('AI 학습 시작하기');
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(
            paragraph.getMaxIntrinsicHeight(paragraph.size.width),
            lessThanOrEqualTo(paragraph.size.height),
          );
          final buttonRect = tester.getRect(find.byType(AppActionButton));
          final labelRect = tester.getRect(label);
          expect(labelRect.top, greaterThanOrEqualTo(buttonRect.top));
          expect(labelRect.bottom, lessThanOrEqualTo(buttonRect.bottom));
          if (scale == 1) {
            expect(tester.getSize(find.byType(AppActionButton)).height, 56);
          }
          await tester.tap(label);
          await tester.pumpAndSettle();
          setButtonState(() => loading = true);
          await tester.pump();
          expect(
            tester.getSize(find.byType(AppActionButton)).height,
            buttonRect.height,
          );
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          await tester.tap(find.byType(AppActionButton));
          expect(presses, scale == 1 ? 1 : 2);
          setButtonState(() => loading = false);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(presses, 2);
      },
    );
  }

  testWidgets('capsule action keeps the label and trailing icon clickable', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: AppActionButton(
                label: '이어서 답하기',
                enabled: true,
                onPressed: () => presses++,
                cornerRadius: 28,
                trailing: const Icon(Icons.arrow_forward_rounded),
              ),
            ),
          ),
        ),
      ),
    );
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(AppActionButton),
        matching: find.byType(Material),
      ),
    );
    expect(
      (material.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(28),
    );
    await tester.tap(find.text('이어서 답하기'));
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    expect(presses, 2);
    expect(tester.takeException(), isNull);
  });
  testWidgets('keeps neutral actions as the default', (tester) async {
    await _pumpButton(tester, tone: AppActionTone.neutral);

    expect(_material(tester).color, AppColors.actionPrimary);
    expect(_label(tester).style?.color, AppColors.textInverse);
  });

  testWidgets('uses the brand palette only when explicitly requested', (
    tester,
  ) async {
    await _pumpButton(tester, tone: AppActionTone.brand);

    expect(_material(tester).color, AppColors.brandAction);
    expect(_label(tester).style?.color, AppColors.onBrandAction);
    expect(
      _inkWell(tester).overlayColor?.resolve({WidgetState.pressed}),
      AppColors.brandPressed,
    );
  });

  testWidgets('preserves the disabled appearance for brand actions', (
    tester,
  ) async {
    await _pumpButton(tester, tone: AppActionTone.brand, enabled: false);

    expect(_material(tester).color, AppColors.actionDisabled);
    expect(_label(tester).style?.color, AppColors.actionDisabledContent);
  });
}

Future<void> _pumpButton(
  WidgetTester tester, {
  required AppActionTone tone,
  bool enabled = true,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AppActionButton(
          key: const Key('action'),
          label: '계속',
          enabled: enabled,
          tone: tone,
          onPressed: () {},
        ),
      ),
    ),
  );
}

Material _material(WidgetTester tester) {
  return tester.widget<Material>(
    find.descendant(
      of: find.byKey(const Key('action')),
      matching: find.byType(Material),
    ),
  );
}

InkWell _inkWell(WidgetTester tester) {
  return tester.widget<InkWell>(
    find.descendant(
      of: find.byKey(const Key('action')),
      matching: find.byType(InkWell),
    ),
  );
}

Text _label(WidgetTester tester) {
  return tester.widget<Text>(
    find.descendant(
      of: find.byKey(const Key('action')),
      matching: find.text('계속'),
    ),
  );
}
