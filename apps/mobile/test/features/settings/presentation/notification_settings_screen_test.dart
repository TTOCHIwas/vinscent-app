// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/features/notifications/data/notification_permission_repository.dart';
import 'package:vinscent/features/settings/application/notification_permission_controller.dart';
import 'package:vinscent/features/settings/application/notification_preferences_controller.dart';
import 'package:vinscent/features/settings/data/notification_preferences.dart';
import 'package:vinscent/features/settings/presentation/notification_settings_screen.dart';
import 'package:vinscent/features/settings/presentation/widgets/settings_group.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';

void main() {
  for (final size in [
    const Size(1240, 790),
    const Size(800, 720),
    const Size(740, 400),
  ]) {
    testWidgets('세로 독 옆에서 마지막 스위치를 누르고 목록 끝 여백을 제한한다 $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationPreferencesControllerProvider.overrideWithBuild(
              (ref, notifier) async => _preferences,
            ),
            notificationPermissionControllerProvider.overrideWithBuild(
              (ref, notifier) async => NotificationPermissionStatus.enabled,
            ),
          ],
          child: const MaterialApp(
            home: AppShell(
              location: '/settings/notifications',
              child: NotificationSettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final list = find.byType(ListView);
      final lastRow = find.widgetWithText(SwitchListTile, '캐릭터가 전하는 소식');
      await tester.scrollUntilVisible(
        lastRow,
        200,
        scrollable: find.descendant(
          of: list,
          matching: find.byType(Scrollable),
        ),
      );
      final toggle = find.descendant(
        of: lastRow,
        matching: find.byType(Switch),
      );
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)),
          )
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(
        tester
            .getRect(find.byType(AppBottomBar))
            .contains(tester.getCenter(toggle)),
        isFalse,
      );
      expect(toggle.hitTestable(), findsOneWidget);
      expect(
        tester
            .getRect(toggle)
            .overlaps(tester.getRect(find.byType(AppBottomBar))),
        isFalse,
      );
      expect(
        tester.getRect(list).right,
        greaterThan(tester.getRect(find.byType(AppBottomBar)).left),
      );
      expect(tester.getRect(lastRow).right, tester.getRect(list).right);
      expect(
        tester.getRect(list).bottom - tester.getRect(lastRow).bottom,
        lessThanOrEqualTo(24),
      );
      expect(tester.getSize(list).height, greaterThan(200));
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('알림 항목을 사용자 작업에 맞는 그룹으로 나누어 보여준다', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationPreferencesControllerProvider.overrideWithBuild(
            (ref, notifier) async => _preferences,
          ),
          notificationPermissionControllerProvider.overrideWithBuild(
            (ref, notifier) async => NotificationPermissionStatus.denied,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: NotificationSettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('notification-settings-card-question-group')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('notification-settings-recording-group')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('notification-settings-couple-group')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('notification-settings-character-group')),
      findsOneWidget,
    );
    expect(find.byType(SwitchListTile), findsNWidgets(8));
    for (final toggle in tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    )) {
      expect(toggle.activeTrackColor, AppColors.controlActive);
      expect(toggle.activeThumbColor, AppColors.onControlActive);
    }
    expect(find.text('상대가 카드를 올렸을 때'), findsOneWidget);
    expect(find.text('새 질문이 도착했을 때'), findsOneWidget);
    expect(find.text('캐릭터가 전하는 소식'), findsOneWidget);
    expect(find.text('질문에 대한 답변이나 새로운 기억이 준비되면 알려줘요'), findsOneWidget);
    expect(find.text('기기 알림이 꺼져 있어요'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '설정 열기'), findsOneWidget);
  });

  testWidgets('기기 알림 허용 상태의 완료 표시에는 중립색을 사용한다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationPreferencesControllerProvider.overrideWithBuild(
            (ref, notifier) async => _preferences,
          ),
          notificationPermissionControllerProvider.overrideWithBuild(
            (ref, notifier) async => NotificationPermissionStatus.enabled,
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: NotificationSettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final completedIcon = tester.widget<Icon>(
      find.byIcon(SettingsIcons.completed),
    );

    expect(completedIcon.color, AppColors.selection);
    expect(completedIcon.size, SettingsIcons.size);
  });

  testWidgets('작은 화면의 큰 글자에서도 기기 알림 설정 버튼을 누를 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationPreferencesControllerProvider.overrideWithBuild(
            (ref, notifier) async => _preferences,
          ),
          notificationPermissionControllerProvider.overrideWithBuild(
            (ref, notifier) async => NotificationPermissionStatus.denied,
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: NotificationSettingsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final status = find.text('기기 알림이 꺼져 있어요');
    final action = find.widgetWithText(TextButton, '설정 열기');
    expect(action.hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(action).dy,
      greaterThan(tester.getBottomLeft(status).dy),
    );
    expect(tester.takeException(), isNull);
  });
}

final _preferences = NotificationPreferences(
  userId: 'user-id',
  partnerAnswerEnabled: true,
  dailyQuestionEnabled: true,
  reminderEnabled: true,
  coupleDisconnectEnabled: true,
  recordingEnabled: true,
  partnerStoryCardEnabled: true,
  coupleActivityEnabled: true,
  aiUpdatesEnabled: true,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);
