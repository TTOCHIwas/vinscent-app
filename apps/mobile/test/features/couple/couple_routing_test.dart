import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/app/app.dart';
import 'package:vinscent/core/date/today_controller.dart';
import 'package:vinscent/features/auth/application/auth_controller.dart';
import 'package:vinscent/features/auth/application/auth_status.dart';
import 'package:vinscent/features/auth/presentation/login_screen.dart';
import 'package:vinscent/features/characters/application/couple_character_controller.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/couple/application/couple_flow_controller.dart';
import 'package:vinscent/features/couple/data/couple.dart';
import 'package:vinscent/features/couple/data/couple_repository.dart';
import 'package:vinscent/features/couple/presentation/couple_entry_screen.dart';
import 'package:vinscent/features/couple/presentation/couple_setup_waiting_screen.dart';
import 'package:vinscent/features/couple/presentation/couple_waiting_screen.dart';
import 'package:vinscent/features/couple/presentation/relationship_start_date_screen.dart';
import 'package:vinscent/features/couple/presentation/question_delivery_time_screen.dart';
import 'package:vinscent/features/characters/presentation/character_editor_screen.dart';
import 'package:vinscent/features/home/presentation/home_screen.dart';
import 'package:vinscent/features/profile/application/profile_controller.dart';
import 'package:vinscent/features/profile/data/user_profile.dart';
import 'package:vinscent/features/safety/application/ugc_safety_policy_controller.dart';
import 'package:vinscent/features/safety/data/ugc_safety_policy_status.dart';
import 'package:vinscent/features/safety/presentation/ugc_safety_policy_screen.dart';

import '../../support/couple_fixtures.dart';
import '../../support/safety_fixtures.dart';

void main() {
  testWidgets('requires the safety policy before couple entry', (tester) async {
    await _pumpApp(
      tester,
      couple: null,
      ugcSafetyPolicy: pendingUgcSafetyPolicyStatus(),
    );

    expect(find.byType(UgcSafetyPolicyScreen), findsOneWidget);
  });

  testWidgets('sends profiled users without a couple to couple entry', (
    tester,
  ) async {
    await _pumpApp(tester, couple: null);

    expect(find.byType(CoupleEntryScreen), findsOneWidget);
  });

  testWidgets('커플 연결 하단에서 계정 변경을 확인하면 로그인으로 돌아간다', (tester) async {
    final auth = _SwitchAccountAuth();
    await _pumpApp(tester, couple: null, auth: auth);
    final action = find.text('계정 관리');
    expect(action.hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(action).dy,
      greaterThan(tester.getBottomLeft(find.text('초대 코드 만들기')).dy),
    );
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.text('다른 계정으로 로그인'));
    await tester.pumpAndSettle();
    expect(auth.calls, 0);
    await tester.tap(find.byKey(const Key('app-confirmation-confirm')));
    await tester.pumpAndSettle();
    expect(auth.calls, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(CoupleEntryScreen), findsNothing);
  });

  testWidgets('코드 입력 중 계정 변경 취소와 로그아웃 실패 시 입력을 보존하고 재시도한다', (tester) async {
    final auth = _SwitchAccountAuth()..fail = true;
    await _pumpApp(tester, couple: null, auth: auth);
    await tester.tap(find.text('코드 입력'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'DEF567');
    await tester.pumpAndSettle();
    final action = find.text('계정 관리');
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.text('다른 계정으로 로그인'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app-confirmation-cancel')));
    await tester.pumpAndSettle();
    expect(auth.calls, 0);
    expect(find.text('DEF567'), findsOneWidget);
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.text('다른 계정으로 로그인'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app-confirmation-confirm')));
    await tester.pumpAndSettle();
    expect(auth.calls, 1);
    expect(find.text('로그아웃하지 못했어요. 다시 시도해 주세요'), findsOneWidget);
    expect(find.text('DEF567'), findsOneWidget);
    auth.fail = false;
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.text('다른 계정으로 로그인'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app-confirmation-confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('초대 대기에서 계정 삭제를 취소하면 초대 상태를 유지한다', (tester) async {
    await _pumpApp(tester, couple: _pendingCouple);
    await tester.tap(find.text('계정 관리'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('계정 삭제'));
    await tester.pumpAndSettle();
    expect(find.text('계정을 삭제할까요?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('app-confirmation-cancel')));
    await tester.pumpAndSettle();
    expect(find.byType(CoupleWaitingScreen), findsOneWidget);
  });

  testWidgets('sends pending couples to waiting screen', (tester) async {
    await _pumpApp(tester, couple: _pendingCouple);

    expect(find.byType(CoupleWaitingScreen), findsOneWidget);
    expect(find.text('계정 관리'), findsOneWidget);
  });

  testWidgets('asks the code-entering member for relationship start date', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      couple: activeCoupleWithoutDate(
        userAId: 'partner-id',
        userBId: _profile.id,
      ),
    );

    expect(find.byType(RelationshipStartDateScreen), findsOneWidget);
    expect(find.text('계정 관리'), findsOneWidget);
  });

  testWidgets(
    'cancels incomplete connection from the relationship date back action',
    (tester) async {
      final repository = _RelationshipSetupRepository(
        activeCoupleWithoutDate(userAId: 'partner-id', userBId: _profile.id),
      );
      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWithBuild(
            (ref, notifier) => AuthStatus.authenticated,
          ),
          profileControllerProvider.overrideWithBuild(
            (ref, notifier) async => _profile,
          ),
          ugcSafetyPolicyControllerProvider.overrideWithBuild(
            (ref, notifier) async => acceptedUgcSafetyPolicyStatus(),
          ),
          coupleRepositoryProvider.overrideWithValue(repository),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const VinscentApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('이전'));
      await tester.pumpAndSettle();
      expect(find.text('커플 연결 설정을 그만둘까?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('app-confirmation-confirm')));
      await tester.pumpAndSettle();

      expect(repository.wasInitialSetupCancelled, isTrue);
      expect(find.byType(CoupleEntryScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    },
  );

  testWidgets('keeps the inviter waiting while initial setup is incomplete', (
    tester,
  ) async {
    await _pumpApp(tester, couple: _activeCoupleWithoutDate);

    expect(find.byType(CoupleSetupWaitingScreen), findsOneWidget);
    expect(find.text('계정 관리'), findsOneWidget);
    expect(find.text('상대방이 설정 중입니다'), findsOneWidget);
  });

  testWidgets('asks the code-entering member to configure a character', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      couple: activeCouple(
        userAId: 'partner-id',
        userBId: _profile.id,
        characterSetupStatus: CoupleCharacterSetupStatus.pending,
      ),
    );

    expect(find.byType(CharacterEditorScreen), findsOneWidget);
    expect(find.text('계정 관리'), findsOneWidget);
    expect(find.text('건너뛰기'), findsOneWidget);
  });

  testWidgets('leaves the introduction for home when partner setup completes', (
    tester,
  ) async {
    final repository = _RelationshipSetupRepository(_activeCoupleWithoutDate);
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWithBuild(
          (ref, notifier) => AuthStatus.authenticated,
        ),
        profileControllerProvider.overrideWithBuild(
          (ref, notifier) async => _profile,
        ),
        ugcSafetyPolicyControllerProvider.overrideWithBuild(
          (ref, notifier) async => acceptedUgcSafetyPolicyStatus(),
        ),
        coupleRepositoryProvider.overrideWithValue(repository),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const VinscentApp(),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(CoupleSetupWaitingScreen), findsOneWidget);
    final drawing = await tester.startGesture(const Offset(100, 350));
    await drawing.moveTo(const Offset(150, 400));
    repository._couple = _activeCouple;
    await container.read(coupleControllerProvider.notifier).refreshSilently();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(CoupleSetupWaitingScreen), findsNothing);
    await drawing.up();
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('asks the code-entering member for a question delivery time', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      couple: activeCoupleWithoutQuestionDeliveryTime(
        userAId: 'partner-id',
        userBId: _profile.id,
        characterSetupStatus: CoupleCharacterSetupStatus.pending,
      ),
    );

    expect(find.byType(QuestionDeliveryTimeScreen), findsOneWidget);
    expect(find.text('계정 관리'), findsOneWidget);
  });

  testWidgets(
    'continues legacy default setup from relationship date to character',
    (tester) async {
      final repository = _RelationshipSetupRepository(
        activeCoupleWithoutDate(
          userAId: 'partner-id',
          userBId: _profile.id,
          characterSetupStatus: CoupleCharacterSetupStatus.defaultCharacter,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWithBuild(
            (ref, notifier) => AuthStatus.authenticated,
          ),
          profileControllerProvider.overrideWithBuild(
            (ref, notifier) async => _profile,
          ),
          ugcSafetyPolicyControllerProvider.overrideWithBuild(
            (ref, notifier) async => acceptedUgcSafetyPolicyStatus(),
          ),
          coupleRepositoryProvider.overrideWithValue(repository),
          coupleCharacterControllerProvider.overrideWithBuild(
            (ref, notifier) async => null,
          ),
          todayControllerProvider.overrideWithBuild(
            (ref, notifier) => DateTime(2026, 7, 18),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const VinscentApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RelationshipStartDateScreen), findsOneWidget);

      final flow = container.read(coupleFlowControllerProvider.notifier);
      flow.updateRelationshipStartDate(DateTime(2026, 7, 1));
      await flow.saveRelationshipStartDate();
      await tester.pumpAndSettle();

      expect(repository.savedDate, DateTime(2026, 7, 1));
      expect(find.byType(CharacterEditorScreen), findsOneWidget);
      expect(find.text('건너뛰기'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    },
  );

  testWidgets('sends fully active couples to home', (tester) async {
    await _pumpApp(tester, couple: _activeCouple);

    expect(find.byType(HomeScreen), findsOneWidget);
  });
}

class _SwitchAccountAuth extends AuthController {
  int calls = 0;
  bool fail = false;

  @override
  AuthStatus build() => AuthStatus.authenticated;

  @override
  Future<void> signOut() async {
    calls++;
    if (fail) throw StateError('sign out failed');
    state = AuthStatus.unauthenticated;
  }
}

Future<void> _pumpApp(
  WidgetTester tester, {
  required Couple? couple,
  AuthController? auth,
  UgcSafetyPolicyStatus? ugcSafetyPolicy,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (auth != null)
          authControllerProvider.overrideWith(() => auth)
        else
          authControllerProvider.overrideWithBuild(
            (ref, notifier) => AuthStatus.authenticated,
          ),
        profileControllerProvider.overrideWithBuild(
          (ref, notifier) async => _profile,
        ),
        ugcSafetyPolicyControllerProvider.overrideWithBuild(
          (ref, notifier) async =>
              ugcSafetyPolicy ?? acceptedUgcSafetyPolicyStatus(),
        ),
        coupleControllerProvider.overrideWithBuild(
          (ref, notifier) async => couple,
        ),
      ],
      child: const VinscentApp(),
    ),
  );

  await tester.pumpAndSettle();
}

final _profile = UserProfile(
  id: 'user-id',
  displayName: 'User',
  birthDate: DateTime(2000),
  onboardingCompletedAt: DateTime(2026),
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _pendingCouple = pendingCouple();

final _activeCoupleWithoutDate = activeCoupleWithoutDate();

final _activeCouple = activeCouple(relationshipStartDate: DateTime(2026));

class _RelationshipSetupRepository implements CoupleRepository {
  _RelationshipSetupRepository(this._couple);

  Couple? _couple;
  DateTime? savedDate;
  bool wasInitialSetupCancelled = false;

  @override
  Future<Couple?> fetchCurrentCouple() async => _couple;

  @override
  Future<Couple> updateRelationshipStartDate(DateTime date) async {
    savedDate = date;
    final couple = _couple!;
    _couple = activeCouple(
      userAId: couple.userAId,
      userBId: couple.userBId!,
      relationshipStartDate: date,
      characterSetupStatus: CoupleCharacterSetupStatus.pending,
    );
    return _couple!;
  }

  @override
  Future<Couple?> cancelInvite() async => null;

  @override
  Future<void> cancelInitialSetup() async {
    wasInitialSetupCancelled = true;
    _couple = null;
  }

  @override
  Future<Couple> createInvite() => throw UnsupportedError('Not used');

  @override
  Future<void> deleteDisconnectedArchiveNow() async {}

  @override
  Future<Couple> disconnectCouple() => throw UnsupportedError('Not used');

  @override
  Future<Couple> joinByCode(String inviteCode) =>
      throw UnsupportedError('Not used');

  @override
  Future<Couple> useDefaultCharacter() => throw UnsupportedError('Not used');
}
