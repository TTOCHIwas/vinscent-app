import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vinscent/features/settings/application/notification_permission_controller.dart';
import 'package:vinscent/features/settings/application/notification_preferences_controller.dart';
import 'package:vinscent/features/settings/data/notification_preferences.dart';
import 'package:vinscent/features/notifications/data/notification_permission_repository.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/safety/application/user_block_providers.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/core/presentation/widgets/app_back_button.dart';
import 'package:vinscent/core/presentation/widgets/app_page_header.dart';
import 'package:vinscent/core/presentation/widgets/app_page_layout.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/features/settings/application/policy_document_links.dart';
import 'package:vinscent/features/settings/data/policy_document_launcher.dart';
import 'package:vinscent/features/settings/presentation/settings_screen.dart';
import 'package:vinscent/features/settings/presentation/widgets/settings_page_header.dart';
import 'package:vinscent/features/settings/presentation/widgets/settings_page_layout.dart';
import 'package:vinscent/features/settings/presentation/widgets/settings_group.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';

void main() {
  final window = TestWidgetsFlutterBinding.ensureInitialized()
      .platformDispatcher
      .implicitView!;
  setUp(() {
    window.devicePixelRatio = 1;
    window.physicalSize = const Size(560, 600);
  });
  tearDown(() {
    window.resetPhysicalSize();
    window.resetDevicePixelRatio();
  });

  testWidgets(
    'landscape settings embeds one shared detail and preserves the portrait list',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pumpSettings(tester);
      expect(
        find.byKey(const ValueKey('landscape-entry-notifications')),
        findsOneWidget,
      );
      expect(find.text('상대가 카드를 올렸을 때'), findsOneWidget);
      final detailScrollable = find
          .descendant(
            of: find.byKey(const ValueKey('landscape-secondary')),
            matching: find.byType(Scrollable),
          )
          .first;
      final lastToggle = find.widgetWithText(SwitchListTile, '캐릭터가 전하는 소식');
      await tester.scrollUntilVisible(
        lastToggle,
        120,
        scrollable: detailScrollable,
      );
      await tester.ensureVisible(lastToggle);
      await tester.pumpAndSettle();
      final detailRect = tester.getRect(
        find.byKey(const ValueKey('landscape-secondary')),
      );
      expect(detailRect.contains(tester.getCenter(lastToggle)), isTrue);
      expect(find.byType(AppPageHeader), findsOneWidget);
      tester.view.physicalSize = const Size(790, 1240);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('settings-row-notifications')),
        findsOneWidget,
      );
      expect(find.byType(SwitchListTile), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'tablet portrait groups use columns only with room at scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(790, 1240);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await _pumpSettings(tester, textScaleFactor: scale);
        final left = tester.getRect(
          find.byKey(const Key('settings-group-notifications')),
        );
        final right = tester.getRect(
          find.byKey(const Key('settings-group-couple')),
        );
        if (scale == 1) {
          expect(left.top, closeTo(right.top, .1));
          expect(left.right, lessThan(right.left));
        } else {
          expect(right.top, greaterThan(left.bottom));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('커플 설정 영역에서 캐릭터 편집 화면을 연다', (tester) async {
    await _pumpSettings(tester);

    expect(find.text('캐릭터 꾸미기'), findsOneWidget);

    await tester.tap(find.text('캐릭터 꾸미기'));
    await tester.pumpAndSettle();

    expect(find.text('character editor'), findsOneWidget);
  });

  testWidgets('캘린더 설정 화면을 연다', (tester) async {
    await _pumpSettings(tester);

    await tester.tap(find.byKey(const Key('settings-row-calendar')));
    await tester.pumpAndSettle();

    expect(find.text('calendar settings'), findsOneWidget);
  });

  testWidgets('계정 설정 화면을 연다', (tester) async {
    await _pumpSettings(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-row-account')),
      240,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings-row-account')));
    await tester.tap(find.byKey(const Key('settings-row-account')));
    await tester.pumpAndSettle();

    expect(find.text('account settings'), findsOneWidget);
  });

  testWidgets('차단한 사용자 관리 화면을 연다', (tester) async {
    await _pumpSettings(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-row-blocked-users')),
      100,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.byKey(const Key('settings-row-blocked-users')));
    await tester.pumpAndSettle();

    expect(find.text('blocked users'), findsOneWidget);
  });

  testWidgets('작은 화면과 확대 글자에서도 설정 항목을 스크롤해 확인한다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpSettings(tester, textScaleFactor: 1.5);

    expect(tester.takeException(), isNull);
    expect(find.byType(Scrollable), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('커플 설정'),
      100,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('커플 설정'), findsOneWidget);
  });

  for (final (route, size, topInset) in [
    ('/settings', const Size(390, 780), 32.0),
    ('/settings/couple', const Size(390, 780), 0.0),
    ('/settings/account/nickname', const Size(390, 780), 64.0),
    ('/settings/notifications', const Size(800, 720), 26.0),
  ]) {
    testWidgets('$route 헤더는 상태 표시줄 바로 아래에서 같은 배경을 사용한다', (tester) async {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: EdgeInsets.only(top: topInset),
            ),
            child: AppShell(
              location: route,
              child: route == '/settings'
                  ? const SettingsScreen()
                  : SettingsPageLayout(
                      title: '상세 설정',
                      grouped: true,
                      onBackPressed: () {},
                      child: const SizedBox.expand(),
                    ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.byType(SettingsPageHeader)).dy, topInset);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        AppColors.settingsBackground,
      );
      expect(
        tester
            .widget<AppPageLayout>(find.byType(AppPageLayout))
            .backgroundColor,
        AppColors.settingsBackground,
      );
    });
  }

  testWidgets('설정 헤더의 뒤로가기 버튼은 화면 끝에서 20px 떨어진다', (tester) async {
    await _pumpSettings(tester);

    final headerLeft = tester.getTopLeft(find.byType(SettingsPageHeader)).dx;
    final backButtonLeft = tester.getTopLeft(find.byType(AppBackButton)).dx;

    expect(backButtonLeft - headerLeft, 20);
    expect(
      find.descendant(
        of: find.byType(SettingsPageHeader),
        matching: find.byType(AppPageHeader),
      ),
      findsOneWidget,
    );
  });

  testWidgets('설정 항목은 섹션별 그룹 목록으로 이어서 보여준다', (tester) async {
    _useTallViewport(tester);
    await _pumpSettings(tester);

    final notificationGroup = find.byKey(
      const Key('settings-group-notifications'),
    );
    final coupleGroup = find.byKey(const Key('settings-group-couple'));
    final accountGroup = find.byKey(const Key('settings-group-account'));
    final policyGroup = find.byKey(const Key('settings-group-policy'));

    expect(
      tester
          .widgetList<SettingsGroup>(find.byType(SettingsGroup))
          .map((group) => group.label),
      ['앱 설정', '커플', '계정 및 안전', '서비스 정보'],
    );
    final rows = tester.widgetList<SettingsNavigationRow>(
      find.byType(SettingsNavigationRow),
    );
    expect(rows.map((row) => row.title), [
      '알림',
      '캘린더',
      '캐릭터 꾸미기',
      '커플 설정',
      '계정 관리',
      '차단한 사용자',
      '개인정보처리방침',
      '서비스 이용약관',
      '고객지원',
    ]);
    expect(rows.map((row) => row.iconData).toSet(), hasLength(9));
    for (final row in rows) {
      final icon = tester.widget<Icon>(find.byIcon(row.iconData));
      expect(icon.icon!.fontFamily, 'Lucide500');
      expect(icon.size, 20);
    }
    expect(
      tester.getSize(find.byKey(const Key('settings-row-calendar'))).height,
      54,
    );
    expect(
      find.descendant(of: accountGroup, matching: find.text('차단한 사용자')),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == const Color(0xFFF5F5F7),
      ),
      findsWidgets,
    );

    expect(notificationGroup, findsOneWidget);
    expect(coupleGroup, findsOneWidget);
    expect(accountGroup, findsOneWidget);
    expect(policyGroup, findsOneWidget);
    expect(
      find.descendant(
        of: notificationGroup,
        matching: find.byKey(const Key('settings-row-notifications')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: coupleGroup,
        matching: find.byKey(const Key('settings-row-character')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: coupleGroup,
        matching: find.byKey(const Key('settings-row-couple')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: accountGroup,
        matching: find.byKey(const Key('settings-row-account')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: policyGroup,
        matching: find.byKey(const Key('settings-row-privacy')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: policyGroup,
        matching: find.byKey(const Key('settings-row-terms')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: policyGroup,
        matching: find.byKey(const Key('settings-row-support')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('가로 설정은 같은 네 그룹에서 상세 화면을 전환한다', (tester) async {
    tester.view.physicalSize = const Size(1240, 790);
    await _pumpSettings(tester);
    final menu = find.byKey(const ValueKey('landscape-primary'));
    for (final heading in ['앱 설정', '커플', '계정 및 안전', '서비스 정보']) {
      expect(
        find.descendant(of: menu, matching: find.text(heading)),
        findsOneWidget,
      );
    }
    final detail = find.byKey(const ValueKey('landscape-secondary'));
    for (final (id, title) in [
      ('notifications', '알림을 받을 수 있어요'),
      ('calendar', '공휴일'),
      ('couple', '연결된 커플이 없어요.'),
      ('account', '닉네임'),
      ('blocked', '차단한 사용자가 없어요'),
    ]) {
      final entry = find.byKey(ValueKey('landscape-entry-$id'));
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: detail, matching: find.text(title)),
        findsOneWidget,
      );
      for (final group in tester.widgetList<SettingsGroup>(
        find.descendant(of: detail, matching: find.byType(SettingsGroup)),
      )) {
        expect(group.radius, 18);
        expect(group.dividerThickness, .5);
      }
    }
    expect(find.byType(AppPageHeader), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('개인정보처리방침을 검증된 외부 주소로 연다', (tester) async {
    _useTallViewport(tester);
    final launcher = _FakePolicyDocumentLauncher();
    await _pumpSettings(
      tester,
      policyDocumentLinks: const PolicyDocumentLinks(
        baseUrl: 'https://policy.danjjan.example',
      ),
      policyDocumentLauncher: launcher,
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-row-privacy')),
      100,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.byKey(const Key('settings-row-privacy')));
    await tester.pumpAndSettle();

    expect(launcher.launchedUris, [
      Uri.parse('https://policy.danjjan.example/privacy'),
    ]);
  });

  testWidgets('정책 주소가 없으면 준비 중 안내를 보여준다', (tester) async {
    _useTallViewport(tester);
    final launcher = _FakePolicyDocumentLauncher();
    await _pumpSettings(
      tester,
      policyDocumentLinks: const PolicyDocumentLinks(baseUrl: ''),
      policyDocumentLauncher: launcher,
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-row-terms')),
      100,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.byKey(const Key('settings-row-terms')));
    await tester.pumpAndSettle();

    expect(launcher.launchedUris, isEmpty);
    expect(find.text('페이지를 준비하고 있어요'), findsOneWidget);
  });

  testWidgets('고객지원 페이지를 검증된 외부 주소로 연다', (tester) async {
    _useTallViewport(tester);
    final launcher = _FakePolicyDocumentLauncher();
    await _pumpSettings(
      tester,
      policyDocumentLinks: const PolicyDocumentLinks(
        baseUrl: 'https://policy.danjjan.example',
      ),
      policyDocumentLauncher: launcher,
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-row-support')),
      100,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.byKey(const Key('settings-row-support')));
    await tester.pumpAndSettle();

    expect(launcher.launchedUris, [
      Uri.parse('https://policy.danjjan.example/support'),
    ]);
  });
}

Future<void> _pumpSettings(
  WidgetTester tester, {
  double textScaleFactor = 1,
  PolicyDocumentLinks policyDocumentLinks = PolicyDocumentLinks.configured,
  PolicyDocumentLauncher policyDocumentLauncher =
      const UrlLauncherPolicyDocumentLauncher(),
}) async {
  final router = GoRouter(
    initialLocation: '/settings',
    routes: [
      GoRoute(
        path: '/settings',
        builder: (context, state) => SettingsScreen(
          policyDocumentLinks: policyDocumentLinks,
          policyDocumentLauncher: policyDocumentLauncher,
        ),
      ),
      GoRoute(
        path: '/settings/calendar',
        builder: (context, state) => const Text('calendar settings'),
      ),
      GoRoute(
        path: '/settings/character',
        builder: (context, state) => const Text('character editor'),
      ),
      GoRoute(
        path: '/settings/account',
        builder: (context, state) => const Text('account settings'),
      ),
      GoRoute(
        path: '/settings/blocked-users',
        builder: (context, state) => const Text('blocked users'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        coupleControllerProvider.overrideWithBuild(
          (ref, notifier) async => null,
        ),
        blockedUsersProvider.overrideWith((ref) async => []),
        notificationPreferencesControllerProvider.overrideWithBuild(
          (ref, notifier) async => _landscapePreferences,
        ),
        notificationPermissionControllerProvider.overrideWithBuild(
          (ref, notifier) async => NotificationPermissionStatus.enabled,
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScaleFactor)),
            child: Scaffold(body: child!),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _FakePolicyDocumentLauncher implements PolicyDocumentLauncher {
  final launchedUris = <Uri>[];

  @override
  Future<bool> launch(Uri uri) async {
    launchedUris.add(uri);
    return true;
  }
}

final _landscapePreferences = NotificationPreferences(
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
