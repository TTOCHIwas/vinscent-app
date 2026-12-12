// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoTextField;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:vinscent/features/ai/application/ai_memory_attention_controller.dart';
import 'package:vinscent/features/ai/application/ai_learning_controller.dart';
import 'package:vinscent/features/ai/application/ai_direct_question_controller.dart';
import 'package:vinscent/features/ai/data/ai_direct_question_history.dart';
import 'package:vinscent/features/ai/data/ai_memory_attention.dart';
import 'package:vinscent/features/ai/data/ai_memory_attention_repository.dart';
import 'package:vinscent/features/ai/data/ai_learning_dashboard.dart';
import 'package:vinscent/features/ai/presentation/ai_screen.dart';
import 'package:vinscent/features/safety/data/safety_report.dart';
import 'package:vinscent/features/safety/data/safety_report_repository.dart';
import 'package:vinscent/core/presentation/widgets/word_boundary_text.dart';
import 'package:vinscent/core/theme/app_colors.dart';
import 'package:vinscent/core/presentation/widgets/app_action_button.dart';
import 'package:vinscent/features/characters/application/couple_character_controller.dart';
import 'package:vinscent/features/characters/presentation/widgets/couple_character_avatar.dart';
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

  for (final leaveMethod in ['stay', 'go', 'push']) {
    testWidgets(
      'landscape unlock respects the active route, leave: $leaveMethod',
      (tester) async {
        tester.view.physicalSize = const Size(1240, 790);
        final controller = _LearningControllerProbe(_dashboard());
        final router = GoRouter(
          initialLocation: '/ai',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('Home target')),
            ),
            GoRoute(
              path: '/monthly',
              builder: (_, _) => const Scaffold(body: Text('Monthly target')),
            ),
            GoRoute(
              path: '/ai',
              builder: (_, _) =>
                  const AppShell(location: '/ai', child: AiScreen()),
              routes: [
                GoRoute(
                  path: 'focused',
                  builder: (_, _) =>
                      const Scaffold(body: Text('Focused target')),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              aiLearningControllerProvider.overrideWith(() => controller),
              aiMemoryAttentionControllerProvider.overrideWithBuild(
                (ref, notifier) async => const AiMemoryAttentionState.empty(),
              ),
              coupleCharacterControllerProvider.overrideWithBuild(
                (ref, notifier) async => null,
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('ai-focused-unlock')));
        await tester.pump();
        if (leaveMethod == 'go') router.go('/home');
        if (leaveMethod == 'push') router.push('/monthly');
        await tester.pumpAndSettle();
        expect(controller.unlocks, 1);
        expect(
          find.text(switch (leaveMethod) {
            'go' => 'Home target',
            'push' => 'Monthly target',
            _ => 'Focused target',
          }).hitTestable(),
          findsOneWidget,
        );
        expect(
          router.routerDelegate.currentConfiguration.last.matchedLocation,
          switch (leaveMethod) {
            'go' => '/home',
            'push' => '/monthly',
            _ => '/ai/focused',
          },
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final inset in [200.0, 240.0]) {
    testWidgets(
      'compact AI root keeps monthly action without back with keyboard $inset',
      (tester) async {
        tester.view.physicalSize = const Size(740, 400);
        addTearDown(tester.view.resetViewInsets);
        final router = GoRouter(
          initialLocation: '/ai',
          routes: [
            GoRoute(
              path: '/ai',
              builder: (_, _) =>
                  const AppShell(location: '/ai', child: AiScreen()),
            ),
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('Home target')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              aiLearningControllerProvider.overrideWithBuild(
                (ref, notifier) async => _dashboard(),
              ),
              aiMemoryAttentionControllerProvider.overrideWithBuild(
                (ref, notifier) async => const AiMemoryAttentionState.empty(),
              ),
              coupleCharacterControllerProvider.overrideWithBuild(
                (ref, notifier) async => null,
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        tester.view.viewInsets = FakeViewPadding(bottom: inset);
        await tester.pumpAndSettle();
        final back = find.byTooltip('뒤로가기').hitTestable();
        expect(back, findsNothing);
        expect(find.byTooltip('월간 회고').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'landscape learning pairs a large character with the primary action',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pump(
        tester,
        _dashboard(enabledFeatures: const {AiFeatureKeys.focusedQuestions}),
        shell: true,
      );
      final scene = find.byKey(const Key('ai-learning-scene'));
      final actions = find.byKey(const Key('ai-learning-actions'));
      expect(
        tester.getRect(scene).right,
        lessThan(tester.getRect(actions).left),
      );
      final character = find.descendant(
        of: scene,
        matching: find.byType(CoupleCharacterAvatar),
      );
      expect(
        tester.widget<CoupleCharacterAvatar>(character).size,
        greaterThanOrEqualTo(240),
      );
      expect(find.byKey(const Key('ai-learning-progress')), findsOneWidget);
      final next = find.byKey(const Key('ai-focused-continue'));
      expect(tester.widget(next), isA<AppActionButton>());
      expect(tester.getSize(next).height, 56);
      expect(find.byKey(const Key('ai-learning-management')), findsNothing);
      expect(find.text('AI 학습 중지'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final unlocked in [false, true]) {
    testWidgets(
      'learning content and action styles match across orientations, unlocked: $unlocked',
      (tester) async {
        Object? portraitAppearance;
        for (final size in [const Size(390, 844), const Size(1240, 790)]) {
          tester.view.physicalSize = size;
          await _pump(
            tester,
            _dashboard(
              enabledFeatures: unlocked
                  ? const {AiFeatureKeys.focusedQuestions}
                  : const {},
            ),
            shell: true,
          );
          final title = _wordBoundaryText('집중 질문');
          final description = _wordBoundaryText(
            unlocked
                ? '남은 질문을 기다리지 않고 이어서 답할 수 있어'
                : '24개의 질문을 기다리지 않고 차례로 답할 수 있어',
          );
          final memory = _wordBoundaryText('24개의 답변이 모이면 기억을 함께 확인할 수 있어');
          expect(title, findsOneWidget);
          expect(description, findsOneWidget);
          expect(memory, findsOneWidget);
          expect(find.text('8 / 24'), findsOneWidget);
          expect(_wordBoundaryText('함께 학습 중'), findsNothing);
          expect(find.text('학습 관리'), findsNothing);
          final action = find.byKey(
            Key(unlocked ? 'ai-focused-continue' : 'ai-focused-unlock'),
          );
          expect(tester.widget(action), isA<AppActionButton>());
          final button = tester.widget<AppActionButton>(action);
          expect(button.label, unlocked ? '이어서 답하기' : '잠금 해제');
          final stop = find.widgetWithText(TextButton, 'AI 학습 중지');
          expect(stop, findsOneWidget);
          final appearance = (
            title: tester.widget<WordBoundaryText>(title).style,
            description: tester.widget<WordBoundaryText>(description).style,
            memory: tester.widget<WordBoundaryText>(memory).style,
            radius: button.cornerRadius,
            tone: button.tone,
            trailing: (button.trailing as Icon?)?.icon,
            background: tester
                .widget<Material>(
                  find.descendant(of: action, matching: find.byType(Material)),
                )
                .color,
            stopColor: tester
                .widget<TextButton>(stop)
                .style
                ?.foregroundColor
                ?.resolve({}),
          );
          if (portraitAppearance == null) {
            portraitAppearance = appearance;
          } else {
            expect(appearance, portraitAppearance);
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets('consent action has the same style in both orientations', (
    tester,
  ) async {
    Object? portraitAppearance;
    for (final size in [const Size(390, 844), const Size(1240, 790)]) {
      tester.view.physicalSize = size;
      await _pump(
        tester,
        _dashboard(myConsent: AiConsentStatus.revoked),
        shell: true,
      );
      final button = tester.widget<AppActionButton>(
        find.byKey(const Key('ai-consent-start')),
      );
      expect(button.label, 'AI 학습 시작하기');
      final appearance = (
        radius: button.cornerRadius,
        tone: button.tone,
        trailing: (button.trailing as Icon?)?.icon,
      );
      if (portraitAppearance == null) {
        portraitAppearance = appearance;
      } else {
        expect(appearance, portraitAppearance);
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'landscape keeps focus unlock as the primary action until access is granted',
    (tester) async {
      tester.view.physicalSize = const Size(800, 720);
      await _pump(tester, _dashboard(), shell: true);
      expect(
        tester.widget(find.byKey(const Key('ai-focused-unlock'))),
        isA<AppActionButton>(),
      );
      expect(find.byKey(const Key('ai-focused-continue')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final status in [
    AiPersonalizationStatus.processing,
    AiPersonalizationStatus.processingError,
    AiPersonalizationStatus.reviewing,
    AiPersonalizationStatus.waitingPartner,
  ]) {
    testWidgets(
      'landscape $status prioritizes its current task without completed progress',
      (tester) async {
        tester.view.physicalSize = const Size(1240, 790);
        await _pump(
          tester,
          _dashboard(
            completedCount: 24,
            personalizationStatus: status,
            memories: [_memory],
            myPendingReviewCount: 1,
          ),
          shell: true,
        );
        expect(find.byKey(const Key('ai-learning-scene')), findsOneWidget);
        expect(find.byKey(const Key('ai-learning-progress')), findsNothing);
        expect(find.byKey(const Key('ai-focused-continue')), findsNothing);
        if (status == AiPersonalizationStatus.reviewing) {
          expect(
            find.byKey(const Key('ai-memory-confirm-memory-id')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('ai-memory-reject-memory-id')),
            findsOneWidget,
          );
        } else {
          expect(
            find.byKey(const Key('ai-memory-confirm-memory-id')),
            findsNothing,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'landscape consent and partner waiting keep the existing actions',
    (tester) async {
      tester.view.physicalSize = const Size(1240, 790);
      await _pump(
        tester,
        _dashboard(myConsent: AiConsentStatus.revoked),
        shell: true,
      );
      expect(find.byKey(const Key('ai-consent-start')), findsOneWidget);
      expect(find.byKey(const Key('ai-focused-unlock')), findsNothing);
      await _pump(
        tester,
        _dashboard(partnerConsent: AiConsentStatus.revoked),
        shell: true,
      );
      expect(_wordBoundaryText('상대방 동의 대기 중'), findsOneWidget);
      expect(find.byKey(const Key('ai-consent-start')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(390, 844), const Size(1240, 790)]) {
    testWidgets('direct stop keeps cancel and confirmation at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      final controller = _LearningControllerProbe(_dashboard());
      await _pump(
        tester,
        _dashboard(),
        controllerFactory: () => controller,
        shell: true,
      );
      final stop = find.text('AI 학습 중지');
      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      expect(find.text('AI 학습을 중지할까요?'), findsOneWidget);
      expect(
        find.byKey(const Key('ai-learning-management-sheet')),
        findsNothing,
      );
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(controller.granted, isNull);
      expect(stop, findsOneWidget);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      expect(find.text('AI 학습을 중지할까요?'), findsOneWidget);
      await tester.tap(find.text('중지'));
      await tester.pumpAndSettle();
      expect(controller.granted, isFalse);
      expect(
        find.byKey(const Key('ai-learning-management-sheet')),
        findsNothing,
      );
      expect(find.byKey(const Key('ai-consent-start')), findsOneWidget);
      expect(find.byKey(const Key('ai-focused-unlock')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('compact and large text layouts retain every learning action', (
    tester,
  ) async {
    for (final size in [
      const Size(740, 400),
      const Size(800, 720),
      const Size(790, 1240),
    ]) {
      tester.view.physicalSize = size;
      await _pump(tester, _dashboard(), textScaleFactor: 2, shell: true);
      expect(find.byKey(const Key('ai-focused-unlock')), findsOneWidget);
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  for (final ready in [false, true]) {
    testWidgets(
      'retrospective entry remains reachable at narrow width, ready: $ready',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await _pump(
          tester,
          _dashboard(
            completedCount: ready ? 24 : 8,
            personalizationStatus: ready
                ? AiPersonalizationStatus.ready
                : AiPersonalizationStatus.collecting,
          ),
          textScaleFactor: 1.6,
        );
        expect(find.text('AI 질문'), findsNothing);
        expect(find.text('월간 회고'), findsNothing);
        expect(find.byTooltip('월간 회고'), findsOneWidget);
        expect(find.byIcon(LucideIcons.bookHeart), findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('ai-monthly-retrospective'))),
          const Size(44, 44),
        );
        expect(
          find.byKey(const Key('ai-monthly-retrospective')).hitTestable(),
          findsOneWidget,
        );
        if (ready) {
          expect(
            find.byKey(const Key('ai-tab-history-action')).hitTestable(),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('ai-tab-memory-action')).hitTestable(),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('shows consent entry before the current member opts in', (
    tester,
  ) async {
    await _pump(tester, _dashboard(myConsent: AiConsentStatus.revoked));

    expect(_wordBoundaryText('서로 알아가기'), findsOneWidget);
    expect(find.byKey(const Key('ai-consent-start')), findsOneWidget);
    expect(find.text('AI 학습 시작하기'), findsOneWidget);
    expect(find.byKey(const Key('ai-learning-progress')), findsOneWidget);
    expect(
      tester.widget<RefreshIndicator>(find.byType(RefreshIndicator)).color,
      AppColors.textMuted,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.descendant(
              of: find.byKey(const Key('ai-learning-progress')),
              matching: find.byType(LinearProgressIndicator),
            ),
          )
          .color,
      AppColors.selection,
    );
  });

  testWidgets('shows partner waiting state after one member consents', (
    tester,
  ) async {
    await _pump(tester, _dashboard(partnerConsent: AiConsentStatus.revoked));

    expect(_wordBoundaryText('상대방 동의 대기 중'), findsOneWidget);
    expect(find.byKey(const Key('ai-consent-start')), findsNothing);
  });

  testWidgets('keeps memory candidates hidden while foundation is collecting', (
    tester,
  ) async {
    await _pump(tester, _dashboard(memories: [_memory]));

    expect(find.text('8 / 24'), findsOneWidget);
    expect(_wordBoundaryText('함께 산책하는 시간을 좋아해요.'), findsNothing);
    expect(_wordBoundaryText('24개의 답변이 모이면 기억을 함께 확인할 수 있어'), findsOneWidget);
  });

  testWidgets('shows only yes and no actions during foundation memory review', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.reviewing,
        memories: [_memory],
        myPendingReviewCount: 1,
      ),
    );

    expect(find.byKey(const Key('ai-learning-progress')), findsNothing);
    expect(find.text('24 / 24'), findsNothing);
    expect(_wordBoundaryText('함께 산책하는 시간을 좋아해요.'), findsOneWidget);
    expect(
      find.byKey(const Key('ai-memory-confirm-memory-id')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ai-memory-reject-memory-id')), findsOneWidget);
    expect(find.text('맞아'), findsOneWidget);
    expect(find.text('아니야'), findsOneWidget);

    final confirmRect = tester.getRect(
      find.byKey(const Key('ai-memory-confirm-memory-id')),
    );
    final rejectRect = tester.getRect(
      find.byKey(const Key('ai-memory-reject-memory-id')),
    );

    expect(confirmRect.width, greaterThan(200));
    expect(rejectRect.width, confirmRect.width);
    expect(rejectRect.top - confirmRect.bottom, greaterThanOrEqualTo(8));
  });

  testWidgets('reports an AI-generated memory candidate', (tester) async {
    final safetyRepository = _FakeSafetyReportRepository();
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.reviewing,
        memories: [_memory],
        myPendingReviewCount: 1,
      ),
      safetyReportRepository: safetyRepository,
    );

    final indicator = find.byKey(
      const ValueKey('ai-memory-generated-indicator-memory-id'),
    );
    expect(indicator, findsOneWidget);

    await tester.tap(indicator);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-generated-content-report')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('safety-report-reason-unsafeAi')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('safety-report-submit')));
    await tester.tap(find.byKey(const Key('safety-report-submit')));
    await tester.pumpAndSettle();

    expect(
      safetyRepository.requests.single.target,
      const SafetyReportTarget(
        type: SafetyReportTargetType.aiMemory,
        id: 'memory-id',
      ),
    );
  });

  testWidgets('shows at most five actionable memories in one review batch', (
    tester,
  ) async {
    final memories = List.generate(
      6,
      (index) =>
          _memory.copyWith(id: 'memory-$index', statement: '기억 문장 $index'),
    );

    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.reviewing,
        memories: memories,
        myPendingReviewCount: memories.length,
      ),
    );

    expect(find.byKey(const Key('ai-memory-confirm-memory-0')), findsOneWidget);
    expect(find.byKey(const Key('ai-memory-confirm-memory-4')), findsOneWidget);
    expect(find.byKey(const Key('ai-memory-confirm-memory-5')), findsNothing);
    expect(_wordBoundaryText('기억 문장 5'), findsNothing);
    expect(find.text('확인할 기억 6개'), findsOneWidget);
  });

  testWidgets('acknowledges only the visible memory review batch', (
    tester,
  ) async {
    final attentionRepository = _FakeAiMemoryAttentionRepository();
    final memories = List.generate(
      6,
      (index) =>
          _memory.copyWith(id: 'memory-$index', statement: '기억 문장 $index'),
    );

    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.reviewing,
        memories: memories,
        myPendingReviewCount: memories.length,
      ),
      memoryAttentionState: const AiMemoryAttentionState(unseenMemoryCount: 6),
      attentionRepository: attentionRepository,
    );

    expect(
      attentionRepository.acknowledgedTargets.map((target) => target.memoryId),
      ['memory-0', 'memory-1', 'memory-2', 'memory-3', 'memory-4'],
    );
  });

  testWidgets('shows ready question header actions without dashboard clutter', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.ready,
        memories: [
          _memory.copyWith(
            id: 'mine',
            scope: AiMemoryScope.personal,
            subjectUserId: 'current-user',
            isMine: true,
            state: AiMemoryState.active,
            canConfirm: false,
          ),
          _memory.copyWith(
            id: 'partner',
            scope: AiMemoryScope.personal,
            subjectUserId: 'partner-user',
            isMine: false,
            state: AiMemoryState.active,
            canConfirm: false,
          ),
        ],
      ),
      directQuestionHistory: _directQuestionHistory(),
    );

    expect(find.byKey(const Key('ai-learning-progress')), findsNothing);
    expect(_wordBoundaryText('물어보기'), findsOneWidget);
    expect(_wordBoundaryText('오늘 2번 더 물어볼 수 있어'), findsOneWidget);
    expect(find.byKey(const Key('ai-tab-history-action')), findsOneWidget);
    expect(find.byKey(const Key('ai-tab-memory-action')), findsOneWidget);
    expect(find.byKey(const Key('ai-memory-summary-open')), findsNothing);
    expect(_wordBoundaryText('함께 학습 중'), findsNothing);
    expect(_wordBoundaryText('우리 둘의 AI가 준비됐어'), findsNothing);
    expect(find.text('기억한 내용'), findsNothing);
    expect(find.text('AI 학습 중지'), findsNothing);
    expect(find.text('너에 대해'), findsNothing);
    expect(find.text('상대에 대해'), findsNothing);
    expect(_wordBoundaryText('함께 산책하는 시간을 좋아해요.'), findsNothing);
  });

  testWidgets('shows unseen memory attention on the ready header action', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.ready,
      ),
      memoryAttentionState: const AiMemoryAttentionState(unseenMemoryCount: 1),
    );

    expect(find.byKey(const Key('ai-tab-memory-attention')), findsOneWidget);
    expect(find.byKey(const Key('ai-direct-question-input')), findsOneWidget);
  });

  testWidgets('shows partner wait until both reviews are resolved', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.waitingPartner,
        partnerPendingReviewCount: 2,
        memories: [_memory],
      ),
    );

    expect(find.byKey(const Key('ai-learning-progress')), findsNothing);
    expect(_wordBoundaryText('상대방이 기억을 확인하는 중'), findsOneWidget);
    expect(_wordBoundaryText('함께 산책하는 시간을 좋아해요.'), findsNothing);
  });

  testWidgets('wraps dashboard status text at a large system text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pump(tester, _dashboard(), textScaleFactor: 2);

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a permanent unlock action before focused access', (
    tester,
  ) async {
    await _pump(tester, _dashboard());

    expect(find.byKey(const Key('ai-focused-unlock')), findsOneWidget);
    expect(find.byKey(const Key('ai-focused-continue')), findsNothing);
  });

  testWidgets('shows a continue action after focused access is unlocked', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(enabledFeatures: const {AiFeatureKeys.focusedQuestions}),
    );

    expect(find.byKey(const Key('ai-focused-unlock')), findsNothing);
    expect(find.byKey(const Key('ai-focused-continue')), findsOneWidget);
  });

  testWidgets('일반 답변 기록이 있어도 재진입하면 첫 화면을 보여준다', (tester) async {
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.ready,
        memories: [
          _memory.copyWith(state: AiMemoryState.active, canConfirm: false),
        ],
      ),
      directQuestionHistory: _directQuestionHistory(),
    );

    final composer = find.byKey(const Key('ai-direct-question-composer'));

    expect(composer, findsOneWidget);
    expect(find.byKey(const Key('ai-direct-guide-character')), findsOneWidget);
    expect(_wordBoundaryText('우리는 쉬는 날에 뭘 하면 잘 맞을까?'), findsNothing);
    expect(_wordBoundaryText('가볍게 걸으며 이야기하는 시간이 잘 어울려'), findsNothing);
    expect(find.text('최근 답변'), findsNothing);
    expect(find.byKey(const Key('ai-direct-history-open')), findsNothing);
    expect(
      find.descendant(
        of: composer,
        matching: find.byKey(const Key('ai-direct-question-input')),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ai-memory-summary-open')), findsNothing);
  });

  testWidgets('답변과 헤더에서 같은 기억 목록을 열고 돌아와도 작성 중인 질문을 유지한다', (tester) async {
    final questions = _AnswerController();
    final router = GoRouter(
      initialLocation: '/ai',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/home', builder: (_, _) => const Scaffold()),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/ai',
                  builder: (_, _) =>
                      const AppShell(location: '/ai', child: AiScreen()),
                  routes: [
                    GoRoute(
                      path: 'memories',
                      builder: (_, _) => const Scaffold(body: Text('기억 목록')),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aiLearningControllerProvider.overrideWithBuild(
            (ref, notifier) async => _dashboard(
              completedCount: 24,
              personalizationStatus: AiPersonalizationStatus.ready,
            ),
          ),
          coupleCharacterControllerProvider.overrideWithBuild(
            (ref, notifier) async => null,
          ),
          aiDirectQuestionControllerProvider.overrideWith(() => questions),
          aiMemoryAttentionControllerProvider.overrideWithBuild(
            (ref, notifier) async => const AiMemoryAttentionState.empty(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump();
    questions.complete();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '우리의 공통점은?');
    for (final key in ['ai-direct-memories', 'ai-tab-memory-action']) {
      final action = find.byKey(Key(key));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('기억 목록'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('우리의 공통점은?'), findsOneWidget);
      expect(find.byKey(const Key('ai-direct-memories')), findsOneWidget);
    }
    router.go('/home');
    await tester.pumpAndSettle();
    router.go('/ai');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ai-direct-guide-character')), findsOneWidget);
    expect(find.text('우리의 공통점은?'), findsOneWidget);
  });

  testWidgets('keeps the ready input fixed below the conversation', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.ready,
      ),
      directQuestionHistory: _directQuestionHistory(),
    );

    final conversation = find.byKey(
      const Key('ai-direct-question-conversation'),
    );
    final inputDock = find.byKey(const Key('ai-direct-question-input-dock'));
    final input = find.byKey(const Key('ai-direct-question-input'));

    expect(conversation, findsOneWidget);
    expect(inputDock, findsOneWidget);
    expect(find.descendant(of: conversation, matching: input), findsNothing);
    expect(find.descendant(of: inputDock, matching: input), findsOneWidget);
    expect(
      tester.getRect(conversation).bottom,
      lessThanOrEqualTo(tester.getRect(inputDock).top),
    );
  });

  testWidgets('가로 화면에서 학습 진행률을 숨기고 질문과 답변을 세로 독 왼쪽에 둔다', (tester) async {
    tester.view.physicalSize = const Size(780, 360);
    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.ready,
      ),
      shell: true,
      showFreshAnswer: true,
    );
    final dock = tester.getRect(find.byKey(const Key('shell-floating-dock')));
    expect(find.byKey(const Key('ai-learning-progress')), findsNothing);
    for (final key in [
      'ai-direct-question-conversation',
      'ai-direct-input-glass',
      'ai-direct-answer-bubble-direct-question-id',
      'ai-direct-latest-question-bubble',
    ]) {
      expect(
        tester.getRect(find.byKey(Key(key))).right,
        lessThanOrEqualTo(dock.left),
      );
    }
    final input = find.byType(CupertinoTextField);
    await tester.tap(input);
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('ai-direct-inline-submit')).hitTestable(),
      findsOneWidget,
    );
    expect(
      tester.widget<CupertinoTextField>(input).focusNode!.hasFocus,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the direct question action above the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await _pump(
      tester,
      _dashboard(
        completedCount: 24,
        personalizationStatus: AiPersonalizationStatus.ready,
      ),
      shell: true,
    );

    final input = find.descendant(
      of: find.byKey(const Key('ai-direct-question-input')),
      matching: find.byType(CupertinoTextField),
    );
    await tester.tap(input);
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    final glass = find.byKey(const Key('ai-direct-input-glass'));
    final submit = find.byKey(const Key('ai-direct-inline-submit'));
    expect(find.byKey(const Key('ai-direct-keyboard-accessory')), findsNothing);
    expect(find.text('0 / 300'), findsNothing);
    expect(tester.getRect(glass).bottom, closeTo(392, .5));
    expect(find.descendant(of: glass, matching: submit), findsOneWidget);
    expect(find.descendant(of: glass, matching: input), findsOneWidget);
    expect(find.byTooltip('물어보기'), findsOneWidget);
  });

  testWidgets(
    'keeps direct questions locked while personalization is collecting',
    (tester) async {
      await _pump(tester, _dashboard());

      expect(
        find.byKey(const Key('ai-direct-question-composer')),
        findsNothing,
      );
    },
  );
}

Finder _wordBoundaryText(String text) {
  return find.byWidgetPredicate(
    (widget) => widget is WordBoundaryText && widget.text == text,
  );
}

Future<void> _pump(
  WidgetTester tester,
  AiLearningDashboard dashboard, {
  double textScaleFactor = 1,
  AiDirectQuestionHistory? directQuestionHistory,
  SafetyReportRepository? safetyReportRepository,
  AiMemoryAttentionState memoryAttentionState =
      const AiMemoryAttentionState.empty(),
  AiMemoryAttentionRepository? attentionRepository,
  bool shell = false,
  bool showFreshAnswer = false,
  AiLearningController Function()? controllerFactory,
}) async {
  final questions = _AnswerController();
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        if (controllerFactory != null)
          aiLearningControllerProvider.overrideWith(controllerFactory)
        else
          aiLearningControllerProvider.overrideWithBuild(
            (ref, notifier) async => dashboard,
          ),
        coupleCharacterControllerProvider.overrideWithBuild(
          (ref, notifier) async => null,
        ),
        if (showFreshAnswer)
          aiDirectQuestionControllerProvider.overrideWith(() => questions)
        else
          aiDirectQuestionControllerProvider.overrideWithBuild(
            (ref, notifier) async =>
                directQuestionHistory ?? _directQuestionHistory(),
          ),
        aiMemoryAttentionControllerProvider.overrideWithBuild(
          (ref, notifier) async => memoryAttentionState,
        ),
        if (attentionRepository != null)
          aiMemoryAttentionRepositoryProvider.overrideWithValue(
            attentionRepository,
          ),
        if (safetyReportRepository != null)
          safetyReportRepositoryProvider.overrideWithValue(
            safetyReportRepository,
          ),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScaleFactor)),
          child: child!,
        ),
        home: shell
            ? const AppShell(location: '/ai', child: AiScreen())
            : const Scaffold(body: AiScreen()),
      ),
    ),
  );
  if (showFreshAnswer) {
    await tester.pump();
    await tester.pump();
    questions.complete();
  }
  await tester.pumpAndSettle();
}

class _LearningControllerProbe extends AiLearningController {
  _LearningControllerProbe(this.dashboard);
  final AiLearningDashboard dashboard;
  bool? granted;
  int unlocks = 0;
  @override
  Future<AiLearningDashboard> build() async => dashboard;
  @override
  Future<void> setConsent({required bool granted}) async {
    this.granted = granted;
    state = AsyncData(
      _dashboard(
        myConsent: granted ? AiConsentStatus.granted : AiConsentStatus.revoked,
      ),
    );
  }

  @override
  Future<void> unlockFocusedQuestions() async {
    unlocks++;
    state = const AsyncLoading();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    state = AsyncData(
      AiLearningDashboard(
        progress: dashboard.progress,
        memories: dashboard.memories,
        enabledFeatures: const {AiFeatureKeys.focusedQuestions},
      ),
    );
  }
}

class _FakeSafetyReportRepository implements SafetyReportRepository {
  final requests = <SafetyReportRequest>[];

  @override
  Future<void> submit(SafetyReportRequest request) async {
    requests.add(request);
  }
}

class _FakeAiMemoryAttentionRepository implements AiMemoryAttentionRepository {
  List<AiMemoryAttentionTarget> acknowledgedTargets = const [];

  @override
  Future<int> acknowledgeMemories(
    List<AiMemoryAttentionTarget> memories,
  ) async {
    acknowledgedTargets = List.unmodifiable(memories);
    return memories.length;
  }

  @override
  Future<AiMemoryAttentionState> fetchState() async {
    return const AiMemoryAttentionState.empty();
  }
}

class _AnswerController extends AiDirectQuestionController {
  @override
  Future<AiDirectQuestionHistory> build() async =>
      _directQuestionHistory(waiting: true);

  void complete() => state = AsyncData(_directQuestionHistory());
}

AiDirectQuestionHistory _directQuestionHistory({bool waiting = false}) {
  return AiDirectQuestionHistory(
    dailyLimit: 3,
    remainingCount: 2,
    questions: [
      AiDirectQuestionEntry(
        id: 'direct-question-id',
        questionText: '우리는 쉬는 날에 뭘 하면 잘 맞을까?',
        status: waiting
            ? AiDirectQuestionStatus.processing
            : AiDirectQuestionStatus.completed,
        resultKind: waiting ? null : AiDirectQuestionResultKind.answered,
        answerText: waiting ? null : '가볍게 걸으며 이야기하는 시간이 잘 어울려',
        followUp: null,
        failureCode: null,
        createdAt: DateTime.utc(2026, 7, 24),
        answeredAt: waiting ? null : DateTime.utc(2026, 7, 24, 0, 1),
      ),
    ],
  );
}

AiLearningDashboard _dashboard({
  AiConsentStatus myConsent = AiConsentStatus.granted,
  AiConsentStatus partnerConsent = AiConsentStatus.granted,
  List<AiMemory> memories = const [],
  int completedCount = 8,
  AiPersonalizationStatus personalizationStatus =
      AiPersonalizationStatus.collecting,
  int myPendingReviewCount = 0,
  int partnerPendingReviewCount = 0,
  Set<String> enabledFeatures = const {},
}) {
  return AiLearningDashboard(
    progress: AiLearningProgress(
      curriculumVersion: 1,
      completedCount: completedCount,
      totalCount: 24,
      stage: AiLearningStage.exploring,
      domainProgress: const {},
      myConsent: myConsent,
      partnerConsent: partnerConsent,
      isEnabled:
          myConsent == AiConsentStatus.granted &&
          partnerConsent == AiConsentStatus.granted,
      foundationComplete: completedCount >= 24,
      memoryProcessingComplete: completedCount >= 24,
      personalizationStatus: personalizationStatus,
      personalizationEnabled:
          personalizationStatus == AiPersonalizationStatus.ready,
      myPendingReviewCount: myPendingReviewCount,
      partnerPendingReviewCount: partnerPendingReviewCount,
    ),
    enabledFeatures: enabledFeatures,
    memories: memories,
  );
}

final _memory = AiMemory(
  id: 'memory-id',
  scope: AiMemoryScope.couple,
  isMine: false,
  kind: 'relationship_pattern',
  statement: '함께 산책하는 시간을 좋아해요.',
  confidence: 0.85,
  state: AiMemoryState.pending,
  confirmedCount: 0,
  requiredConfirmationCount: 2,
  canConfirm: true,
  evidenceCount: 2,
  createdAt: DateTime.utc(2026, 7, 20),
  updatedAt: DateTime.utc(2026, 7, 20),
);

extension on AiMemory {
  AiMemory copyWith({
    String? id,
    AiMemoryScope? scope,
    String? subjectUserId,
    bool? isMine,
    String? statement,
    AiMemoryState? state,
    bool? canConfirm,
  }) {
    return AiMemory(
      id: id ?? this.id,
      scope: scope ?? this.scope,
      subjectUserId: subjectUserId ?? this.subjectUserId,
      isMine: isMine ?? this.isMine,
      kind: kind,
      statement: statement ?? this.statement,
      confidence: confidence,
      state: state ?? this.state,
      myDecision: myDecision,
      confirmedCount: confirmedCount,
      requiredConfirmationCount: requiredConfirmationCount,
      canConfirm: canConfirm ?? this.canConfirm,
      evidenceCount: evidenceCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
