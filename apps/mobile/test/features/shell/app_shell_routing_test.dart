import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/app/app.dart';
import 'package:vinscent/core/assets/app_icons.dart';
import 'package:vinscent/core/date/today_controller.dart';
import 'package:vinscent/core/presentation/widgets/app_svg_icon.dart';
import 'package:vinscent/core/presentation/widgets/app_glass_surface.dart';
import 'package:vinscent/core/presentation/widgets/app_page_header.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/core/theme/app_typography.dart';
import 'package:vinscent/features/auth/application/auth_controller.dart';
import 'package:vinscent/features/auth/application/auth_status.dart';
import 'package:vinscent/features/ai/presentation/ai_direct_question_screen.dart';
import 'package:vinscent/features/ai/presentation/ai_memory_screen.dart';
import 'package:vinscent/features/ai/application/ai_direct_question_controller.dart';
import 'package:vinscent/features/ai/application/ai_learning_controller.dart';
import 'package:vinscent/features/ai/data/ai_direct_question_history.dart';
import 'package:vinscent/features/ai/data/ai_learning_dashboard.dart';
import 'package:vinscent/features/ai/presentation/widgets/ai_tab_header.dart';
import 'package:vinscent/features/calendar/presentation/calendar_screen.dart';
import 'package:vinscent/features/calendar/presentation/widgets/calendar_month_story_cell.dart';
import 'package:vinscent/features/characters/application/couple_character_controller.dart';
import 'package:vinscent/features/characters/presentation/character_editor_screen.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/home/presentation/home_screen.dart';
import 'package:vinscent/features/monthly_retrospective/application/monthly_retrospective_controller.dart';
import 'package:vinscent/features/monthly_retrospective/data/monthly_retrospective.dart';
import 'package:vinscent/features/monthly_retrospective/presentation/monthly_retrospective_screen.dart';
import 'package:vinscent/features/profile/application/profile_controller.dart';
import 'package:vinscent/features/profile/data/user_profile.dart';
import 'package:vinscent/features/safety/application/ugc_safety_policy_controller.dart';
import 'package:vinscent/features/questions/data/daily_question.dart';
import 'package:vinscent/features/questions/data/daily_question_answer_state.dart';
import 'package:vinscent/features/questions/data/daily_question_detail_snapshot.dart';
import 'package:vinscent/features/questions/data/daily_question_read_repository.dart';
import 'package:vinscent/features/questions/presentation/today_question_answer_screen.dart';
import 'package:vinscent/features/recordings/application/couple_recording_overview_controller.dart';
import 'package:vinscent/features/recordings/data/couple_recording.dart';
import 'package:vinscent/features/recordings/presentation/recording_library_screen.dart';
import 'package:vinscent/features/recordings/presentation/recording_slot_artwork_editor_screen.dart';
import 'package:vinscent/features/recordings/presentation/widgets/character_recording_control.dart';
import 'package:vinscent/features/settings/presentation/settings_screen.dart';
import 'package:vinscent/features/settings/presentation/widgets/settings_page_header.dart';
import 'package:vinscent/features/shell/presentation/app_shell.dart';
import 'package:vinscent/features/shell/application/shell_navigation_guard.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_bottom_bar.dart';
import 'package:vinscent/features/shell/presentation/widgets/app_header.dart';
import 'package:vinscent/features/shell/presentation/widgets/shell_tab.dart';
import 'package:vinscent/features/story_loops/data/story_loop_question_detail.dart';
import 'package:vinscent/features/story_loops/data/story_loop_question_summary.dart';
import 'package:vinscent/features/story_loops/data/story_loop_read_repository.dart';
import 'package:vinscent/features/story_loops/data/story_loop_status.dart';

import '../../support/couple_fixtures.dart';
import '../../support/question_answer_fixtures.dart';
import '../../support/safety_fixtures.dart';
import '../../support/story_loop_fixtures.dart';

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

  testWidgets('가로 독 뒤까지 스크롤하고 마지막 설정 항목은 독 위에서 누른다', (tester) async {
    tester.view.physicalSize = const Size(390, 640);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
      recordingOverview: _recordingOverviewWithCurrentAudio(),
      stubAiLists: true,
    );
    final router = GoRouter.of(tester.element(find.byType(AppHeader)));
    final dock = find.byType(AppBottomBar);
    final dockRect = tester.getRect(dock);
    expect(
      tester.getRect(find.byKey(const Key('home-stage-scroll'))).bottom,
      640,
    );
    for (final path in [
      '/home/recordings',
      '/ai/ask',
      '/ai/memories',
      '/settings',
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      final viewport = find.byType(ListView);
      expect(viewport, findsOneWidget, reason: path);
      expect(tester.getRect(viewport).bottom, 640, reason: path);
      expect(tester.getRect(dock), dockRect);
    }
    final scroll = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ListView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    final support = find.byKey(const Key('settings-row-support'));
    scroll.jumpTo(scroll.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(support.hitTestable(), findsOneWidget);
    expect(
      dockRect.top - tester.getRect(support).bottom,
      inInclusiveRange(0, 24),
    );
    scroll.jumpTo(scroll.maxScrollExtent - 64);
    await tester.pumpAndSettle();
    expect(tester.getRect(support).overlaps(dockRect), isTrue);
    expect(tester.getRect(dock), dockRect);
  });
  for (final size in [
    const Size(390, 844),
    const Size(1240, 790),
    const Size(740, 400),
  ]) {
    testWidgets('browsing routes keep dock, glass and geometry at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        stubRecordingOverview: true,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      final dockFinder = find.byType(AppBottomBar);
      final glassFinder = find.descendant(
        of: dockFinder,
        matching: find.byType(AppGlassSurface),
      );
      final dock = tester.element(dockFinder);
      final glass = tester.element(glassFinder);
      final rect = tester.getRect(dockFinder);
      for (final path in [
        '/calendar?date=2026-05-30',
        '/ai',
        '/ai/ask',
        '/ai/memories',
        '/home/recordings',
        '/settings',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tester.element(dockFinder), same(dock), reason: path);
        expect(tester.element(glassFinder), same(glass), reason: path);
        expect(tester.getRect(dockFinder), rect, reason: path);
        if (path == '/ai' || path.startsWith('/calendar?')) {
          expect(find.byTooltip('뒤로가기').hitTestable(), findsNothing);
        }
      }
      router.go('/calendar?date=2026-05-30');
      await tester.pumpAndSettle();
      final calendar = tester.element(find.byType(CalendarScreen));
      router.push('/monthly');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.element(dockFinder), same(dock));
      expect(tester.getRect(dockFinder), rect);
      await tester.pumpAndSettle();
      expect(_tabs(tester)[1].isSelected, isTrue);
      if (size.width > size.height) {
        expect(
          rect.top -
              tester.getRect(find.byTooltip('뒤로가기').hitTestable()).bottom,
          12,
        );
      }
      router.pop();
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(CalendarScreen)), same(calendar));
      expect(_selectedCalendarDate(tester), DateTime(2026, 5, 30));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'answer task covers persistent dock and restores detail on close',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: myAnswerOnlyState(),
        stubRecordingOverview: true,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/home/question');
      await tester.pumpAndSettle();
      final dock = tester.element(find.byType(AppBottomBar));
      final detail = tester.element(find.byType(TodayQuestionAnswerScreen));
      router.push('/home/question/edit');
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomBar), findsNothing);
      expect(dock.mounted, isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(AppBottomBar)), same(dock));
      expect(
        tester.element(find.byType(TodayQuestionAnswerScreen)),
        same(detail),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('landscape AI root hides back and system back respects guard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1240, 790);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: myAnswerOnlyState(),
      stubRecordingOverview: true,
    );
    final router = GoRouter.of(tester.element(find.byType(AppHeader)));
    router.go('/ai');
    await tester.pumpAndSettle();
    final guard = ProviderScope.containerOf(
      tester.element(find.byType(AiTabHeader)),
    ).read(shellNavigationGuardProvider);
    final owner = Object();
    var confirmations = 0;
    guard.register(owner, '/ai', () async {
      confirmations++;
      return false;
    });
    final back = find.byTooltip('뒤로가기').hitTestable();
    expect(back, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(confirmations, 1);
    expect(router.routeInformationProvider.value.uri.path, '/ai');
    guard.unregister(owner);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/home');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'landscape floating dock keeps the body full width and touches outside pass through',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: myAnswerOnlyState(),
        stubRecordingOverview: true,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/calendar?date=2026-05-30');
      await tester.pumpAndSettle();
      final calendar = tester.getRect(find.byType(CalendarScreen));
      final dock = tester.getRect(find.byType(AppBottomBar));
      expect(calendar.width, 1240);
      expect(dock.bottom, greaterThan(750));
      expect(dock.right, lessThanOrEqualTo(1240));
      expect(dock.top, greaterThan(500));
      final selected = _selectedCalendarDate(tester);
      final detail = tester.getRect(
        find.byKey(const Key('calendar-landscape-detail')),
      );
      await tester.dragFrom(
        Offset(detail.center.dx, dock.top - 40),
        const Offset(-220, 0),
      );
      await tester.pumpAndSettle();
      expect(
        _selectedCalendarDate(tester),
        selected.add(const Duration(days: 1)),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'home icon returns to root after a previously opened question and retains calendar date',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: myAnswerOnlyState(),
        stubRecordingOverview: true,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/home/question');
      await tester.pumpAndSettle();
      router.go('/calendar?date=2026-05-30');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.home_rounded));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(TodayQuestionAnswerScreen), findsNothing);
      await tester.tap(find.byIcon(Icons.calendar_today_rounded));
      await tester.pumpAndSettle();
      expect(_selectedCalendarDate(tester), DateTime(2026, 5, 30));
      expect(tester.takeException(), isNull);
    },
  );
  for (final dirty in [false, true]) {
    testWidgets(
      'direct retrospective system back has one owner, dirty: $dirty',
      (tester) async {
        await _pumpApp(
          tester,
          question: _dailyQuestion,
          todayAnswerState: pendingAnswerState,
          retrospective: _retrospective,
        );
        final router = GoRouter.of(tester.element(find.byType(AppHeader)));
        router.go('/monthly');
        await tester.pumpAndSettle();
        if (dirty) {
          await tester.ensureVisible(
            find.byKey(const Key('monthly-reflection')),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(CupertinoTextField), '직접 진입 초안');
          await tester.pumpAndSettle();
        }
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        if (dirty) {
          expect(find.text('작성 중인 답변이 있어요'), findsOneWidget);
          await tester.tap(find.text('계속 작성'));
          await tester.pumpAndSettle();
          expect(find.byType(MonthlyRetrospectiveScreen), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tester.tap(find.text('닫기'));
          await tester.pumpAndSettle();
        }
        expect(router.routeInformationProvider.value.uri.path, '/ai');
        expect(find.byType(AiTabHeader), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final legacy in ['/ai/monthly-record', '/calendar/monthly/record']) {
    testWidgets('legacy $legacy preserves the record date', (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('$legacy?date=2026-05-30');
      await tester.pumpAndSettle();
      final record = tester.widget<CalendarScreen>(find.byType(CalendarScreen));
      expect(record.initialDate, DateTime(2026, 5, 30));
      expect(
        GoRouterState.of(tester.element(find.byType(CalendarScreen))).uri.path,
        '/monthly/record',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(MonthlyRetrospectiveScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final source in ['/ai', '/calendar?date=2026-05-30']) {
    testWidgets('independent retrospective returns to $source', (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go(source);
      await tester.pumpAndSettle();
      final dock = tester.element(find.byType(AppBottomBar));
      final glass = tester.element(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.byType(AppGlassSurface),
        ),
      );
      final dockRect = tester.getRect(find.byType(AppBottomBar));
      if (source == '/ai') {
        expect(find.text('AI 질문'), findsNothing);
        await tester.tap(find.byKey(const Key('ai-monthly-retrospective')));
      } else {
        router.push('/monthly');
      }
      await tester.pumpAndSettle();
      expect(find.byType(MonthlyRetrospectiveScreen), findsOneWidget);
      expect(find.byType(AiTabHeader), findsNothing);
      expect(
        _tabs(tester).where((tab) => tab.isSelected).map((tab) => tab.label),
        [source == '/ai' ? 'AI' : '달력'],
      );
      expect(tester.element(find.byType(AppBottomBar)), same(dock));
      expect(
        tester.element(
          find.descendant(
            of: find.byType(AppBottomBar),
            matching: find.byType(AppGlassSurface),
          ),
        ),
        same(glass),
      );
      expect(tester.getRect(find.byType(AppBottomBar)), dockRect);
      expect(tester.getRect(find.byType(AppPageHeader)).top, 56);
      expect(tester.getCenter(find.byTooltip('뒤로가기')), const Offset(44, 84));
      await tester.tap(find.byTooltip('뒤로가기'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.toString(), source);
      expect(tester.element(find.byType(AppBottomBar)), same(dock));
      expect(find.byType(MonthlyRetrospectiveScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'independent retrospective guards bottom navigation and system back',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/ai');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ai-monthly-retrospective')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('monthly-reflection')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), '함께 남긴 초안');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ShellTab).first);
      await tester.pumpAndSettle();
      expect(find.text('작성 중인 답변이 있어요'), findsOneWidget);
      await tester.tap(find.text('계속 작성'));
      await tester.pumpAndSettle();
      expect(
        GoRouterState.of(
          tester.element(find.byType(MonthlyRetrospectiveScreen)),
        ).uri.path,
        '/monthly',
      );
      expect(
        tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField))
            .controller!
            .text,
        '함께 남긴 초안',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/ai');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'record detail returns to the same retrospective page and draft',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/ai');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ai-monthly-retrospective')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('monthly-reflection')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), '보존할 초안');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('그날의 기록 보기'));
      await tester.pumpAndSettle();
      final recapScroll = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(SingleChildScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      final recapOffset = recapScroll.pixels;
      await tester.tap(find.text('그날의 기록 보기'));
      await tester.pumpAndSettle();
      expect(
        GoRouterState.of(tester.element(find.byType(CalendarScreen))).uri.path,
        '/monthly/record',
      );
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(
        _tabs(tester).where((tab) => tab.isSelected).map((tab) => tab.label),
        ['AI'],
      );
      for (var index = 0; index < 3; index++) {
        await tester.tap(find.byType(ShellTab).at(index));
        await tester.pumpAndSettle();
        expect(find.text('작성 중인 답변이 있어요'), findsOneWidget);
        await tester.tap(find.text('계속 작성'));
        await tester.pumpAndSettle();
        expect(
          GoRouterState.of(tester.element(find.byType(CalendarScreen)))
              .uri
              .path,
          '/monthly/record',
        );
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        GoRouterState.of(
          tester.element(find.byType(MonthlyRetrospectiveScreen)),
        ).uri.path,
        '/monthly',
      );
      expect(find.text('그날의 기록 보기').hitTestable(), findsOneWidget);
      expect(recapScroll.pixels, closeTo(recapOffset, 0.01));
      await tester.ensureVisible(find.byKey(const Key('monthly-reflection')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField))
            .controller!
            .text,
        '보존할 초안',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'discarding a draft from record detail allows leaving the retrospective',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/ai');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ai-monthly-retrospective')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('monthly-reflection')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), '닫을 초안');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('그날의 기록 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('그날의 기록 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ShellTab).first);
      await tester.pumpAndSettle();
      expect(find.text('작성 중인 답변이 있어요'), findsOneWidget);
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(MonthlyRetrospectiveScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('direct retrospective entry closes to AI', (tester) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
      retrospective: _retrospective,
    );
    final router = GoRouter.of(tester.element(find.byType(AppHeader)));
    router.go('/monthly');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('뒤로가기'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/ai');
    expect(tester.takeException(), isNull);
  });
  testWidgets('shell tab and system back respect the monthly draft guard', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );
    final router = GoRouter.of(tester.element(find.byType(AppHeader)));
    router.go('/ai');
    await tester.pumpAndSettle();
    final guard = ProviderScope.containerOf(
      tester.element(find.byType(AppShell)),
    ).read(shellNavigationGuardProvider);
    var confirmations = 0;
    guard.register(Object(), '/ai', () async {
      confirmations++;
      return false;
    });
    await tester.tap(find.byType(ShellTab).at(0));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/ai');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/ai');
    expect(confirmations, 2);
  });
  testWidgets('monthly record route returns to its AI page on back', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );
    final router = GoRouter.of(tester.element(find.byType(AppHeader)));
    router.go('/ai');
    await tester.pumpAndSettle();
    router.push('/ai/monthly-record?date=2026-05-30');
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(
      GoRouterState.of(tester.element(find.byType(CalendarScreen))).uri.path,
      '/monthly/record',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/ai');
    expect(find.byType(AiTabHeader), findsOneWidget);
  });
  testWidgets('widget launch URI does not become a GoRouter location', (
    tester,
  ) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue =
        'vinscent://widget/record?homeWidget';
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );

    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.textContaining('GoException'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '\uc778\uc99d\ub41c \ud648 \uacbd\ub85c\uc5d0 shell\uacfc \uc9c8\ubb38\uc744 \ubcf4\uc5ec\uc900\ub2e4',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
      );

      expect(find.byType(AppHeader), findsOneWidget);
      expect(find.byType(AppBottomBar), findsOneWidget);
      final shellScaffoldFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Scaffold &&
            widget.bottomNavigationBar?.key ==
                const Key('shell-bottom-bar-motion'),
      );
      expect(shellScaffoldFinder, findsOneWidget);
      expect(tester.widget<Scaffold>(shellScaffoldFinder).extendBody, isTrue);
      expect(
        tester.getSize(find.byType(AppBottomBar)).height,
        AppShell.bottomBarHeight,
      );
      expect(AppShell.bottomBarHeight, 90);
      expect(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.byType(LiquidGlassLayer),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppBottomBar),
          matching: find.byType(AppGlassSurface),
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
      final bottomBar = find.byType(AppBottomBar);
      expect(
        find.descendant(of: bottomBar, matching: find.byType(Expanded)),
        findsNWidgets(3),
      );
      expect(
        tester
            .getSize(
              find.descendant(of: bottomBar, matching: find.byType(ClipRRect)),
            )
            .height,
        64,
      );
      final bottomBarRect = tester.getRect(bottomBar);
      final surfaceRect = tester.getRect(
        find.descendant(of: bottomBar, matching: find.byType(ClipRRect)),
      );
      expect(surfaceRect.top - bottomBarRect.top, 8);
      expect(bottomBarRect.bottom - surfaceRect.bottom, 18);
      final characterControlRect = tester.getRect(
        find.byKey(CharacterRecordingControl.controlKey),
      );
      expect(
        surfaceRect.top - characterControlRect.bottom,
        greaterThanOrEqualTo(20),
      );
      expect(tester.widget<Icon>(find.byIcon(Icons.home_rounded)).size, 24);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.home_rounded)).color,
        AppColors.shellBottomBarIconSelected,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.calendar_today_rounded)).color,
        AppColors.shellBottomBarIconIdle,
      );
      expect(
        find.descendant(
          of: bottomBar,
          matching: find.byType(AnimatedContainer),
        ),
        findsNWidgets(3),
      );
      expect(find.byTooltip('\ud648'), findsOneWidget);
      expect(find.byTooltip('\ub2ec\ub825'), findsOneWidget);
      expect(find.byTooltip('AI'), findsOneWidget);
      expect(find.text('AI'), findsNothing);
      expect(find.text('D+2'), findsOneWidget);
      final dayCountText = tester.widget<Text>(find.text('D+2'));
      expect(dayCountText.style?.fontSize, 24);
      expect(dayCountText.style?.fontFamily, AppTypography.accentFontFamily);
      final headerRow = tester.widget<Row>(
        find.byKey(const Key('app-header-layout')),
      );
      expect(headerRow.mainAxisAlignment, MainAxisAlignment.spaceBetween);
      expect(
        find.byKey(const Key('app-header-recording-library')),
        findsOneWidget,
      );
      final recordingLibraryIcon = tester.widget<AppSvgIcon>(
        find.descendant(
          of: find.byKey(const Key('app-header-recording-library')),
          matching: find.byType(AppSvgIcon),
        ),
      );
      expect(recordingLibraryIcon.assetName, AppIcons.cassetteTape);
      expect(recordingLibraryIcon.color, Colors.black);
      expect(find.byTooltip('\ub179\uc74c \ubcf4\uad00\ud568'), findsOneWidget);
      final settingsAction = find.byKey(const Key('app-header-settings'));
      expect(settingsAction, findsOneWidget);
      expect(
        find.descendant(
          of: settingsAction,
          matching: find.byIcon(Icons.settings_outlined),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('\uc124\uc815'), findsOneWidget);
      expect(find.text('\uc124\uc815'), findsNothing);
      expect(find.byType(ShellTab), findsNWidgets(3));
      expect(find.text(_dailyQuestion.questionText), findsOneWidget);
      expect(find.text('\uc624\ub298\uc758 \uc2a4\ud1a0\ub9ac'), findsNothing);
    },
  );

  testWidgets('header recording shortcut opens the existing library route', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
      stubRecordingOverview: true,
    );

    await tester.tap(find.byKey(const Key('app-header-recording-library')));
    await tester.pumpAndSettle();

    expect(find.byType(RecordingLibraryScreen), findsOneWidget);
    expect(find.byType(AppHeader), findsNothing);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(SettingsPageHeader)).dy,
      AppShell.topMinHeight,
    );
    expect(
      GoRouterState.of(tester.element(find.byType(RecordingLibraryScreen)))
          .uri
          .path,
      '/home/recordings',
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('an empty recording slot opens the combined creation route', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
      recordingOverview: _recordingOverviewWithCurrentAudio(),
    );

    await tester.tap(find.byKey(const Key('app-header-recording-library')));
    await tester.pumpAndSettle();
    final addSlotAction = find.byKey(const Key('recording-library-add-slot'));
    expect(addSlotAction, findsOneWidget);
    expect(
      find.descendant(
        of: addSlotAction,
        matching: find.byIcon(Icons.add_rounded),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('\uc2ac\ub86f \ucd94\uac00'), findsOneWidget);
    expect(find.text('\uc2ac\ub86f \ucd94\uac00'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('recording-library-empty-slot-save-1')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RecordingSlotArtworkEditorScreen), findsOneWidget);
    expect(
      GoRouterState.of(
        tester.element(find.byType(RecordingSlotArtworkEditorScreen)),
      ).uri.path,
      '/home/recordings/create/1',
    );
  });

  testWidgets('하단바 탭은 넓은 터치 영역과 안쪽 타원형 피드백을 제공한다', (tester) async {
    var pressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Center(
            child: SizedBox(
              width: 120,
              height: 64,
              child: ShellTab(
                label: '홈',
                icon: Icons.home_rounded,
                isSelected: true,
                onPressed: () => pressed = true,
              ),
            ),
          ),
        ),
      ),
    );

    final tab = find.byType(ShellTab);
    final inkWell = find.descendant(of: tab, matching: find.byType(InkWell));
    final feedback = find.descendant(
      of: tab,
      matching: find.byType(AnimatedContainer),
    );
    final tabRect = tester.getRect(tab);
    final feedbackRect = tester.getRect(feedback);
    final selectedIcon = tester.widget<Icon>(
      find.descendant(of: tab, matching: find.byIcon(Icons.home_rounded)),
    );

    expect(tester.getRect(inkWell), tabRect);
    expect(selectedIcon.color, AppColors.shellBottomBarIconSelected);
    expect(feedbackRect.left - tabRect.left, 8);
    expect(tabRect.right - feedbackRect.right, 8);
    expect(feedbackRect.top - tabRect.top, 8);
    expect(tabRect.bottom - feedbackRect.bottom, 8);

    BoxDecoration feedbackDecoration() {
      return tester.widget<AnimatedContainer>(feedback).decoration!
          as BoxDecoration;
    }

    final borderRadius = feedbackDecoration().borderRadius! as BorderRadius;
    expect(borderRadius.topLeft.x, feedbackRect.height / 2);
    expect(feedbackDecoration().color, Colors.transparent);

    final gesture = await tester.startGesture(
      Offset(tabRect.left + 2, tabRect.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(feedbackDecoration().color, isNot(Colors.transparent));

    await gesture.up();
    await tester.pumpAndSettle();

    expect(pressed, isTrue);
    expect(feedbackDecoration().color, Colors.transparent);
  });

  testWidgets(
    'bottom bar\uc640 header\ub85c shell route\ub97c \uc774\ub3d9\ud55c\ub2e4',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
      );

      await tester.tap(find.byType(ShellTab).at(1));
      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsNothing);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(_tabs(tester)[1].isSelected, isTrue);
      expect(
        _scrollBottomPadding(tester, find.byType(CalendarScreen)),
        40 + tester.getSize(find.byType(AppBottomBar)).height,
      );

      await tester.tap(find.byType(ShellTab).at(2));
      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsNothing);
      expect(find.byType(AiTabHeader), findsOneWidget);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(_tabs(tester)[2].isSelected, isTrue);
      expect(
        find.byKey(const Key('app-header-recording-library')),
        findsNothing,
      );
      expect(find.byKey(const Key('app-header-settings')), findsNothing);

      await tester.tap(find.byType(ShellTab).at(0));
      await tester.pumpAndSettle();

      final settingsControl = find.byKey(const Key('app-header-settings'));
      await tester.tap(settingsControl);
      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsNothing);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.byType(SettingsScreen), findsOneWidget);
    },
  );

  testWidgets('hides the bottom bar only while the calendar is expanded', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );
    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();

    final bottomBar = find.byType(AppBottomBar);
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(tester.getRect(bottomBar).top, lessThan(screenHeight));

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();

    expect(tester.getRect(bottomBar).top, greaterThanOrEqualTo(screenHeight));

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, -1000),
    );
    await tester.pumpAndSettle();

    expect(tester.getRect(bottomBar).bottom, lessThanOrEqualTo(screenHeight));

    await tester.drag(
      find.byKey(const Key('calendar-scroll-view')),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(CalendarScreen))).go('/home');
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.getRect(bottomBar).bottom, lessThanOrEqualTo(screenHeight));

    GoRouter.of(tester.element(find.byType(HomeScreen))).go('/calendar');
    await tester.pumpAndSettle();

    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(tester.getRect(bottomBar).top, greaterThanOrEqualTo(screenHeight));
  });

  testWidgets(
    'monthly record viewport cannot overwrite the main calendar dock state',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/calendar');
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('calendar-scroll-view')),
        const Offset(0, 1000),
      );
      await tester.pumpAndSettle();
      final dock = tester.element(find.byType(AppBottomBar));
      expect(
        tester.getRect(find.byType(AppBottomBar)).top,
        greaterThanOrEqualTo(600),
      );
      router.push('/monthly/record?date=2026-05-30');
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('calendar-scroll-view')),
        const Offset(0, 1000),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('calendar-scroll-view')),
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/calendar');
      expect(tester.element(find.byType(AppBottomBar)), same(dock));
      expect(
        tester.getRect(find.byType(AppBottomBar)).top,
        greaterThanOrEqualTo(600),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('집중 질문 경로에는 전용 헤더만 보여준다', (tester) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    GoRouter.of(tester.element(find.byType(AppHeader))).go('/ai/focused');
    await tester.pumpAndSettle();

    expect(find.byType(AppHeader), findsNothing);
    expect(find.byType(SettingsPageHeader), findsOneWidget);
    expect(find.text('집중 질문'), findsOneWidget);
  });

  testWidgets('지난 질문 경로에는 전용 헤더만 보여준다', (tester) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    GoRouter.of(tester.element(find.byType(AppHeader))).go('/ai/ask');
    await tester.pumpAndSettle();

    expect(find.byType(AiDirectQuestionScreen), findsOneWidget);
    expect(find.byType(AppHeader), findsNothing);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(find.byType(SettingsPageHeader), findsOneWidget);
    expect(find.text('지난 질문'), findsOneWidget);
  });

  testWidgets('기억한 내용 경로에는 전용 헤더만 보여준다', (tester) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    GoRouter.of(tester.element(find.byType(AppHeader))).go('/ai/memories');
    await tester.pumpAndSettle();

    expect(find.byType(AiMemoryScreen), findsOneWidget);
    expect(find.byType(AppHeader), findsNothing);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(find.byType(SettingsPageHeader), findsOneWidget);
    expect(find.text('기억한 내용'), findsOneWidget);
  });

  testWidgets('root tab switches without keeping the previous page onstage', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pump();

    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(CalendarScreen), findsOneWidget);
  });

  for (final delay in [0, 16, 100, 300]) {
    testWidgets(
      'calendar survives month change followed by AI after ${delay}ms',
      (tester) async {
        await _usePhoneSurface(tester);
        await _pumpApp(
          tester,
          question: _dailyQuestion,
          todayAnswerState: pendingAnswerState,
        );
        final router = GoRouter.of(tester.element(find.byType(AppHeader)));
        await tester.tap(find.byType(ShellTab).at(1));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar-next-month')));
        await tester.pump(Duration(milliseconds: delay));
        await tester.tap(find.byType(ShellTab).at(2));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/ai');
        await tester.tap(find.byType(ShellTab).at(1));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/calendar');
        expect(find.byType(CalendarScreen), findsOneWidget);
        expect(_selectedCalendarDate(tester), DateTime(2026, 6, 30));
      },
    );
  }

  testWidgets('late calendar month callback cannot replace the AI branch', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );
    final router = GoRouter.of(tester.element(find.byType(AppHeader)));
    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();
    final monthAction = find.descendant(
      of: find.byKey(const Key('calendar-next-month')),
      matching: find.byType(InkWell),
    );
    final onMonthPressed = tester.widget<InkWell>(monthAction).onTap!;
    await tester.tap(find.byType(ShellTab).at(2));
    await tester.pumpAndSettle();
    onMonthPressed();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/ai');
    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/calendar');
  });

  testWidgets(
    'record month navigation preserves its recap draft and calendar origin',
    (tester) async {
      await _usePhoneSurface(tester);
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
        retrospective: _retrospective,
      );
      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/calendar?date=2026-05-30');
      await tester.pumpAndSettle();
      router.push('/monthly');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('monthly-reflection')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), '돌아와서 이어 쓸 초안');
      router.push('/monthly/record?date=2026-05-30&source=recap');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar-next-month')));
      await tester.pumpAndSettle();
      final recordContext = tester.element(find.byType(CalendarScreen));
      expect(GoRouterState.of(recordContext).uri.path, '/monthly/record');
      expect(
        GoRouterState.of(recordContext).uri.queryParameters['date'],
        '2026-06-30',
      );
      expect(
        GoRouterState.of(recordContext).uri.queryParameters['source'],
        'recap',
      );
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(MonthlyRetrospectiveScreen), findsOneWidget);
      expect(
        tester
            .widget<CupertinoTextField>(find.byType(CupertinoTextField))
            .controller
            ?.text,
        '돌아와서 이어 쓸 초안',
      );
      await tester.tap(find.byTooltip('뒤로가기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/calendar');
      expect(_selectedCalendarDate(tester), DateTime(2026, 5, 30));
    },
  );

  testWidgets('root tabs preserve their local view state', (tester) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();

    final previousDateCell = find.byWidgetPredicate(
      (widget) =>
          widget is CalendarMonthStoryCell &&
          widget.date == DateTime(2026, 5, 30),
    );
    final previousDateTapTarget = find
        .ancestor(of: previousDateCell, matching: find.byType(InkWell))
        .first;
    tester.widget<InkWell>(previousDateTapTarget).onTap!();
    await tester.pump();
    expect(_selectedCalendarDate(tester), DateTime(2026, 5, 30));

    await tester.tap(find.byType(ShellTab).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();

    expect(_selectedCalendarDate(tester), DateTime(2026, 5, 30));
  });

  testWidgets('root tabs restore nested routes and reselect to their root', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    GoRouter.of(tester.element(find.byType(AppHeader)))
        .go('/calendar/question?date=2026-05-30');
    await tester.pumpAndSettle();
    expect(find.byType(TodayQuestionAnswerScreen), findsOneWidget);

    await tester.tap(find.byType(ShellTab).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();

    expect(find.byType(TodayQuestionAnswerScreen), findsOneWidget);
    expect(
      GoRouterState.of(tester.element(find.byType(TodayQuestionAnswerScreen)))
          .uri
          .path,
      '/calendar/question',
    );

    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();

    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(find.byType(TodayQuestionAnswerScreen), findsNothing);
  });

  testWidgets('system back returns from secondary tabs to home', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.byType(ShellTab).at(2));
    await tester.pumpAndSettle();
    expect(_tabs(tester)[2].isSelected, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('shell roots claim Android back handling before the gesture', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    final platformCalls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    platformCalls.clear();
    await tester.tap(find.byType(ShellTab).at(1));
    await tester.pumpAndSettle();
    expect(_lastFrameworkHandlesBack(platformCalls), isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    platformCalls.clear();
    await tester.tap(find.byType(ShellTab).at(2));
    await tester.pumpAndSettle();
    expect(_lastFrameworkHandlesBack(platformCalls), isTrue);
  });

  testWidgets(
    'home exits only after a second back within the confirmation window',
    (tester) async {
      await _usePhoneSurface(tester);
      final platformCalls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        platformCalls.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
      );
      expect(_lastFrameworkHandlesBack(platformCalls), isTrue);

      platformCalls.clear();
      await tester.binding.handlePopRoute();
      await tester.pump();

      expect(find.text('종료하려면 다시 누르세요.'), findsOneWidget);
      expect(_systemPopCalls(platformCalls), isEmpty);
      final exitSnackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(exitSnackBar.behavior, SnackBarBehavior.floating);
      expect(exitSnackBar.shape, isA<StadiumBorder>());
      expect(exitSnackBar.backgroundColor, Colors.black);
      expect(
        exitSnackBar.padding,
        const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      );
      final exitText = exitSnackBar.content as Text;
      expect(exitText.textAlign, TextAlign.center);
      expect(exitText.maxLines, 1);
      expect(exitText.softWrap, isFalse);
      expect(exitText.style?.fontFamily, AppTypography.fontFamily);
      expect(
        exitSnackBar.width,
        closeTo(tester.getSize(find.text(exitText.data!)).width + 24, 0.1),
      );

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(_systemPopCalls(platformCalls), hasLength(1));
    },
  );

  testWidgets('home exit confirmation expires after two seconds', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    final platformCalls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    platformCalls.clear();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 2));
    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(_systemPopCalls(platformCalls), isEmpty);
    expect(find.text('종료하려면 다시 누르세요.'), findsOneWidget);
  });

  testWidgets('system back returns from settings to previous shell page', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    final settingsControl = find.byKey(const Key('app-header-settings'));
    await tester.tap(settingsControl);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(
      GoRouter.of(tester.element(find.byType(SettingsScreen))).canPop(),
      isTrue,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('system back unwinds answer edit, question detail, and home', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    await tester.tap(find.text(_dailyQuestion.questionText));
    await tester.pumpAndSettle();
    expect(find.byType(TodayQuestionAnswerEditScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TodayQuestionAnswerScreen), findsOneWidget);
    expect(find.byType(CupertinoTextField), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('system back returns from calendar question to calendar', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    GoRouter.of(tester.element(find.byType(AppHeader)))
        .go('/calendar/question?date=2026-05-30');
    await tester.pumpAndSettle();
    expect(find.byType(TodayQuestionAnswerScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScreen), findsOneWidget);
  });

  testWidgets('system back restores calendar-sourced answer edit route', (
    tester,
  ) async {
    await _usePhoneSurface(tester);
    await _pumpApp(
      tester,
      question: _dailyQuestion,
      todayAnswerState: pendingAnswerState,
    );

    GoRouter.of(tester.element(find.byType(AppHeader)))
        .go('/home/question/edit?source=calendar&date=2026-05-31');
    await tester.pumpAndSettle();
    expect(find.byType(TodayQuestionAnswerEditScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final questionScreen = find.byType(TodayQuestionAnswerScreen);
    expect(questionScreen, findsOneWidget);
    expect(
      GoRouter.of(tester.element(questionScreen))
          .routeInformationProvider
          .value
          .uri
          .path,
      '/calendar/question',
    );
    expect(_tabs(tester)[1].isSelected, isTrue);
  });

  testWidgets(
    '\ub0b4 \ub2f5\ubcc0\uc774 \uc5c6\uc73c\uba74 \uc9c8\ubb38 \ud0ed\uc73c\ub85c \ub2f5\ubcc0 \uc791\uc131 route\ub97c \uc5f0\ub2e4',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
      );

      final question = find.text(_dailyQuestion.questionText);
      expect(question.hitTestable(), findsOneWidget);

      await tester.tap(question);
      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsNothing);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(find.byType(TodayQuestionAnswerEditScreen), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsOneWidget);
    },
  );

  testWidgets(
    '\ub0b4 \ub2f5\ubcc0\uc774 \uc788\uc73c\uba74 \uc9c8\ubb38 \uc77d\uae30 \uc804\uc6a9 route\ub97c \uc5f0\ub2e4',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: myAnswerOnlyState(),
      );

      expect(find.text(_dailyQuestion.questionText), findsNothing);
      GoRouter.of(tester.element(find.byType(AppHeader))).go('/home/question');
      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsNothing);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.byType(TodayQuestionAnswerScreen), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsNothing);
      expect(_tabs(tester).first.isSelected, isTrue);
      expect(
        _scrollBottomPadding(tester, find.byType(TodayQuestionAnswerScreen)),
        40 + tester.getSize(find.byType(AppBottomBar)).height,
      );
    },
  );

  testWidgets(
    '\uc591\ucabd \ub2f5\ubcc0 \uc644\ub8cc \uc0c1\ud0dc\uc758 \uc9c8\ubb38 \uc77d\uae30 route\ub97c \uc5f0\ub2e4',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: completedAnswerState,
      );

      expect(find.text(_dailyQuestion.questionText), findsNothing);
      expect(
        find.text(
          'AI \ud55c \uc904 \ud3c9\uc774 \uc5ec\uae30\uc5d0 \ud45c\uc2dc\ub420 \uc608\uc815\uc774\uc5d0\uc694.',
        ),
        findsNothing,
      );

      GoRouter.of(tester.element(find.byType(AppHeader))).go('/home/question');
      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsNothing);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.byType(TodayQuestionAnswerScreen), findsOneWidget);
      expect(find.byType(CupertinoTextField), findsNothing);
      expect(_tabs(tester).first.isSelected, isTrue);
    },
  );

  testWidgets(
    '\ub2ec\ub825 \ud0ed\uc758 \ub0a0\uc9dc \uc9c8\ubb38 route\ub97c \uc5f0\ub2e4',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
      );

      GoRouter.of(tester.element(find.byType(AppHeader)))
          .go('/calendar/question?date=2026-05-30');
      await tester.pumpAndSettle();

      expect(find.byType(AppHeader), findsNothing);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.byType(TodayQuestionAnswerScreen), findsOneWidget);
      expect(find.text('history question'), findsOneWidget);
      expect(_tabs(tester)[1].isSelected, isTrue);
    },
  );

  testWidgets(
    '\uae30\uc874 \uce90\ub9ad\ud130 \uacbd\ub85c\ub97c \uc124\uc815 \uce90\ub9ad\ud130 \uacbd\ub85c\ub85c \uc774\ub3d9\ud55c\ub2e4',
    (tester) async {
      await _pumpApp(
        tester,
        question: _dailyQuestion,
        todayAnswerState: pendingAnswerState,
      );

      final router = GoRouter.of(tester.element(find.byType(AppHeader)));
      router.go('/home/character');
      await tester.pumpAndSettle();

      expect(find.byType(CharacterEditorScreen), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        '/settings/character',
      );
    },
  );
}

Future<void> _usePhoneSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(360, 780));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

final _retrospective = MonthlyRetrospective.fromJson({
  'couple_id': 'couple-id',
  'month': '2026-05-01',
  'available_until': '2026-07-01T00:00:00Z',
  'recorded_days': 2,
  'card_count': 0,
  'card_count_complete': true,
  'completed_questions': 0,
  'has_records': true,
  'ai_enabled': false,
  'title': '우리의 5월',
  'content_status': 'basic',
  'moments': [
    {'date': '2026-05-30', 'question': '다시 함께하고 싶은 일은?', 'cards': []},
  ],
  'reflection': {
    'id': 'r',
    'question': '다음 달 함께하고 싶은 일은?',
    'source': 'basic',
    'partner_answer_exists': false,
    'version': 0,
  },
});

Future<void> _pumpApp(
  WidgetTester tester, {
  required DailyQuestion question,
  required DailyQuestionAnswerState todayAnswerState,
  bool stubRecordingOverview = false,
  bool stubAiLists = false,
  CoupleRecordingOverview? recordingOverview,
  MonthlyRetrospective? retrospective,
}) async {
  final storyLoopRepository = FakeStoryLoopReadRepository(
    todaySummary: sampleTodaySummary(
      coupleDate: _today,
      loopStatus: _summaryStatusFor(todayAnswerState),
      question: StoryLoopQuestionSummary(
        question: question,
        myAnswerExists: todayAnswerState.hasMyAnswer,
        partnerAnswerExists: todayAnswerState.partnerAnswerExists,
        answerCount: todayAnswerState.answerCount,
      ),
    ),
    details: {
      _today: sampleStoryLoopDetail(
        coupleDate: _today,
        canAnswerQuestion: true,
        loopStatus: _summaryStatusFor(todayAnswerState),
        question: StoryLoopQuestionDetail(
          question: question,
          answerState: todayAnswerState,
        ),
      ),
      DateTime(2026, 5, 30): sampleStoryLoopDetail(
        coupleDate: DateTime(2026, 5, 30),
        canAnswerQuestion: false,
        question: StoryLoopQuestionDetail(
          question: _historyQuestion,
          answerState: _historyAnswerState,
        ),
      ),
    },
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (stubAiLists) ...[
          aiDirectQuestionControllerProvider.overrideWithBuild(
            (ref, notifier) async => const AiDirectQuestionHistory(
              dailyLimit: 3,
              remainingCount: 3,
              questions: [],
            ),
          ),
          aiLearningControllerProvider.overrideWithBuild(
            (ref, notifier) async => const AiLearningDashboard(
              progress: AiLearningProgress(
                curriculumVersion: 1,
                completedCount: 24,
                totalCount: 24,
                stage: AiLearningStage.ready,
                domainProgress: {},
                myConsent: AiConsentStatus.granted,
                partnerConsent: AiConsentStatus.granted,
                isEnabled: true,
                foundationComplete: true,
                memoryProcessingComplete: true,
                personalizationStatus: AiPersonalizationStatus.ready,
                personalizationEnabled: true,
                myPendingReviewCount: 0,
                partnerPendingReviewCount: 0,
              ),
              memories: [],
            ),
          ),
        ],
        if (retrospective != null)
          monthlyRetrospectiveControllerProvider.overrideWithBuild(
            (ref, notifier) async => retrospective,
          ),
        authControllerProvider.overrideWithBuild(
          (ref, notifier) => AuthStatus.authenticated,
        ),
        profileControllerProvider.overrideWithBuild(
          (ref, notifier) async => _profile,
        ),
        ugcSafetyPolicyControllerProvider.overrideWithBuild(
          (ref, notifier) async => acceptedUgcSafetyPolicyStatus(),
        ),
        coupleControllerProvider.overrideWithBuild(
          (ref, notifier) async => _activeCouple,
        ),
        coupleCharacterControllerProvider.overrideWithBuild(
          (ref, notifier) async => null,
        ),
        if (stubRecordingOverview || recordingOverview != null)
          coupleRecordingOverviewControllerProvider.overrideWithBuild(
            (ref, notifier) => recordingOverview,
          ),
        todayControllerProvider.overrideWithBuild((ref, notifier) => _today),
        storyLoopReadRepositoryProvider.overrideWithValue(storyLoopRepository),
        dailyQuestionReadRepositoryProvider.overrideWithValue(
          _StoryLoopBackedDailyQuestionReadRepository(
            today: _today,
            storyLoopRepository: storyLoopRepository,
          ),
        ),
      ],
      child: const VinscentApp(),
    ),
  );

  await tester.pumpAndSettle();
}

class _StoryLoopBackedDailyQuestionReadRepository
    implements DailyQuestionReadRepository {
  const _StoryLoopBackedDailyQuestionReadRepository({
    required this.today,
    required this.storyLoopRepository,
  });

  final DateTime today;
  final StoryLoopReadRepository storyLoopRepository;

  @override
  Future<DailyQuestionDetailSnapshot?> fetchDetail(DateTime? date) async {
    final detail = await storyLoopRepository.fetchDetail(date ?? today);
    final question = detail?.question;
    if (detail == null || question == null) {
      return null;
    }

    return DailyQuestionDetailSnapshot(
      coupleId: detail.coupleId,
      coupleDate: detail.coupleDate,
      accessMode: detail.accessMode,
      canAnswerQuestion: detail.canAnswerQuestion,
      question: question.question,
      answerState: question.answerState,
    );
  }
}

CoupleRecordingOverview _recordingOverviewWithCurrentAudio() {
  final recordedAt = DateTime.utc(2026, 7, 18);
  return CoupleRecordingOverview(
    slotLimit: 1,
    currentRecording: CurrentCoupleRecording(
      recordingId: 'recording-current',
      senderUserId: _profile.id,
      durationMs: 1000,
      recordedAt: recordedAt,
      revision: 1,
      updatedAt: recordedAt,
      audioUrl: 'https://example.com/current.m4a',
    ),
    savedSlots: const [],
  );
}

StoryLoopStatus _summaryStatusFor(DailyQuestionAnswerState state) {
  if (state.hasMyAnswer && state.partnerAnswerExists) {
    return StoryLoopStatus.completed;
  }

  if (state.hasMyAnswer || state.partnerAnswerExists) {
    return StoryLoopStatus.answeredByOne;
  }

  return StoryLoopStatus.questionGenerated;
}

double _scrollBottomPadding(WidgetTester tester, Finder screen) {
  final calendarDetailPadding = find.descendant(
    of: screen,
    matching: find.byKey(const Key('calendar-detail-padding')),
  );
  if (calendarDetailPadding.evaluate().isNotEmpty) {
    expect(calendarDetailPadding, findsOneWidget);
    return tester
        .widget<Padding>(calendarDetailPadding)
        .padding
        .resolve(TextDirection.ltr)
        .bottom;
  }

  final scrollView = find.descendant(
    of: screen,
    matching: find.byType(SingleChildScrollView),
  );
  expect(scrollView, findsOneWidget);
  return tester
          .widget<SingleChildScrollView>(scrollView)
          .padding
          ?.resolve(TextDirection.ltr)
          .bottom ??
      0;
}

List<ShellTab> _tabs(WidgetTester tester) {
  return tester.widgetList<ShellTab>(find.byType(ShellTab)).toList();
}

DateTime _selectedCalendarDate(WidgetTester tester) {
  return tester
      .widgetList<CalendarMonthStoryCell>(find.byType(CalendarMonthStoryCell))
      .singleWhere((cell) => cell.isSelected)
      .date;
}

bool? _lastFrameworkHandlesBack(List<MethodCall> calls) {
  final matchingCalls = calls.where(
    (call) => call.method == 'SystemNavigator.setFrameworkHandlesBack',
  );
  return matchingCalls.isEmpty ? null : matchingCalls.last.arguments as bool;
}

Iterable<MethodCall> _systemPopCalls(List<MethodCall> calls) {
  return calls.where((call) => call.method == 'SystemNavigator.pop');
}

final _today = DateTime(2026, 5, 31);

final _profile = UserProfile(
  id: 'user-id',
  displayName: '\uc5f0\uc778',
  birthDate: DateTime(2000),
  onboardingCompletedAt: DateTime(2026),
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _activeCouple = activeCouple(
  relationshipStartDate: DateTime(2026, 5, 30),
  currentDate: _today,
);

final _dailyQuestion = DailyQuestion(
  dailyQuestionId: 'daily-question-id',
  coupleId: 'couple-id',
  questionId: 'question-id',
  questionText: 'today question',
  questionSource: QuestionSource.curated,
  questionCategory: 'daily',
  questionMood: 'warm',
  assignedDate: _today,
  status: DailyQuestionStatus.pending,
);

final _historyQuestion = DailyQuestion(
  dailyQuestionId: 'history-daily-question-id',
  coupleId: 'couple-id',
  questionId: 'history-question-id',
  questionText: 'history question',
  questionSource: QuestionSource.curated,
  questionCategory: 'daily',
  questionMood: 'warm',
  assignedDate: DateTime(2026, 5, 30),
  status: DailyQuestionStatus.completed,
);

const _historyAnswerState = DailyQuestionAnswerState(
  dailyQuestionId: 'history-daily-question-id',
  status: DailyQuestionStatus.completed,
  myAnswerId: 'answer-id',
  myAnswerText: 'history answer',
  partnerAnswerExists: true,
  partnerAnswerId: 'partner-answer-id',
  partnerAnswerText: 'partner answer',
  answerCount: 2,
);
