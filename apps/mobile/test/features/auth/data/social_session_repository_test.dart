import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vinscent/features/auth/data/apple_auth_client.dart';
import 'package:vinscent/features/auth/data/social_auth_failure.dart';
import 'package:vinscent/features/auth/data/social_session_repository.dart';

const tokens = AppleLoginTokens(
  idToken: 'id',
  rawNonce: 'nonce',
  authorizationCode: 'code',
  givenName: ' Test ',
  familyName: ' User ',
);

Session session(String id) => Session(
  accessToken: 'sample',
  tokenType: 'bearer',
  user: User(
    id: id,
    appMetadata: const {},
    userMetadata: null,
    aud: 'authenticated',
    createdAt: '',
  ),
);

class _Auth extends Fake implements GoTrueClient {
  Session? result = session('one');
  @override
  Session? currentSession = session('one');
  AuthException? exchangeError;
  Object? saved;
  void Function()? onSave;

  @override
  Future<AuthResponse> signInWithIdToken({
    required OAuthProvider provider,
    required String idToken,
    String? accessToken,
    String? nonce,
    String? captchaToken,
  }) async {
    expect(provider, OAuthProvider.apple);
    expect(idToken, tokens.idToken);
    expect(nonce, tokens.rawNonce);
    if (exchangeError != null) throw exchangeError!;
    return AuthResponse(session: result);
  }

  @override
  Future<UserResponse> updateUser(
    UserAttributes attributes, {
    String? emailRedirectTo,
  }) async {
    saved = attributes.data;
    onSave?.call();
    return UserResponse.fromJson({});
  }
}

void main() {
  late _Auth auth;
  late SupabaseSocialSessionRepository repository;
  setUp(() {
    auth = _Auth();
    repository = SupabaseSocialSessionRepository(auth: auth);
  });

  Future<void> expectFailure(String code) => expectLater(
    repository.signInWithApple(tokens),
    throwsA(
      isA<SocialAuthFailure>()
          .having(
            (e) => e.reason,
            'reason',
            SocialAuthFailureReason.supabaseSessionFailed,
          )
          .having((e) => e.diagnosticCode, 'safe code', code),
    ),
  );

  test('saves trimmed names for the signed-in user', () async {
    await repository.signInWithApple(tokens);
    expect(auth.saved, {
      'full_name': 'Test User',
      'given_name': 'Test',
      'family_name': 'User',
    });
  });

  test('no name skips update', () async {
    await repository.signInWithApple(
      const AppleLoginTokens(
        idToken: 'id',
        rawNonce: 'nonce',
        authorizationCode: 'code',
      ),
    );
    expect(auth.saved, isNull);
  });

  test('metadata error preserves successful sign-in', () async {
    auth.onSave = () =>
        throw const AuthException('update failed', statusCode: '403');
    await repository.signInWithApple(tokens);
    expect(auth.saved, isNotNull);
  });

  test('missing response session fails even with a cached session', () async {
    auth.result = null;
    await expectFailure('A-EMPTY');
    expect(auth.saved, isNull);
  });

  test('different active user prevents metadata write', () async {
    auth.currentSession = session('two');
    await expectFailure('A-LOST');
    expect(auth.saved, isNull);
  });

  test('session loss during failed update still fails sign-in', () async {
    auth.onSave = () {
      auth.currentSession = null;
      throw const AuthException('signed out');
    };
    await expectFailure('A-LOST');
  });

  test('account switch during successful update is detected', () async {
    auth.onSave = () => auth.currentSession = session('two');
    await expectFailure('A-LOST');
  });

  test('distinguishes disabled signup from other 422 responses', () async {
    auth.exchangeError = const AuthException(
      'private',
      statusCode: '422',
      code: 'signup_disabled',
    );
    await expectFailure('A-SIGNUP');
    expect(auth.saved, isNull);
    auth.exchangeError = const AuthException(
      'private',
      statusCode: '422',
      code: 'validation_failed',
    );
    await expectFailure('A-422');
  });

  for (final status in ['400', '403', '500', '403-private', null]) {
    test('exchange status $status only exposes a safe code', () async {
      auth.exchangeError = AuthException('private', statusCode: status);
      await expectFailure(switch (status) {
        '400' || '403' || '500' => 'A-$status',
        _ => 'A-EXCHANGE',
      });
      expect(auth.saved, isNull);
    });
  }
}
