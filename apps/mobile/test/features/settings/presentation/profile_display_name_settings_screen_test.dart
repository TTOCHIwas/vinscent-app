// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/profile/application/profile_display_name_editor_controller.dart';
import 'package:vinscent/features/profile/application/profile_display_name_editor_state.dart';
import 'package:vinscent/features/settings/presentation/profile_display_name_settings_screen.dart';

void main() {
  testWidgets('닉네임 설정은 변경된 유효한 이름에만 저장을 허용한다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileDisplayNameEditorControllerProvider.overrideWithBuild(
            (ref, notifier) async => const ProfileDisplayNameEditorState(
              originalValue: '또치',
              value: '또치',
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ProfileDisplayNameSettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final saveFinder = find.byKey(const Key('profile-display-name-save'));
    expect(tester.widget<IconButton>(saveFinder).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('profile-display-name-field')),
      '초코',
    );
    await tester.pump();

    expect(tester.widget<IconButton>(saveFinder).onPressed, isNotNull);
  });
}
