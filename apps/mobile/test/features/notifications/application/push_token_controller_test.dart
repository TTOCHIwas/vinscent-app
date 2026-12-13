import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/auth/application/auth_controller.dart';
import 'package:vinscent/features/auth/application/auth_status.dart';
import 'package:vinscent/features/notifications/application/push_token_controller.dart';
import 'package:vinscent/features/notifications/data/push_token_repository.dart';

void main() {
  test('로그아웃 후 늦게 끝난 등록은 이전 계정의 토큰 구독을 다시 만들지 않는다', () async {
    final wait = Completer<void>();
    final started = Completer<void>();
    final repository = _FakePushTokenRepository()
      ..onRegister = () {
        started.complete();
        return wait.future;
      };
    addTearDown(repository.dispose);
    var status = AuthStatus.authenticated;
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWithBuild((ref, notifier) => status),
        pushTokenRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.read(pushTokenControllerProvider);
    await started.future;
    status = AuthStatus.unauthenticated;
    container.invalidate(authControllerProvider);
    await container.read(pushTokenControllerProvider.future);
    wait.complete();
    await Future<void>.delayed(Duration.zero);
    repository.emitTokenRefresh('stale');
    await Future<void>.delayed(Duration.zero);
    expect(repository.registeredTokens, isEmpty);
  });

  test('does not register push token before authentication', () async {
    final repository = _FakePushTokenRepository();
    addTearDown(repository.dispose);
    final container = _container(
      authStatus: AuthStatus.unauthenticated,
      repository: repository,
    );
    addTearDown(container.dispose);

    await container.read(pushTokenControllerProvider.future);

    expect(repository.calls, isEmpty);
  });

  test('registers current device token after authentication', () async {
    final repository = _FakePushTokenRepository();
    addTearDown(repository.dispose);
    final container = _container(
      authStatus: AuthStatus.authenticated,
      repository: repository,
    );
    addTearDown(container.dispose);

    await container.read(pushTokenControllerProvider.future);

    expect(repository.calls, [
      'configureForegroundNotifications',
      'registerCurrentDeviceToken',
    ]);
  });

  test('registers refreshed push token after authentication', () async {
    final repository = _FakePushTokenRepository();
    addTearDown(repository.dispose);
    final container = _container(
      authStatus: AuthStatus.authenticated,
      repository: repository,
    );
    addTearDown(container.dispose);

    await container.read(pushTokenControllerProvider.future);
    repository.emitTokenRefresh('refreshed-token');
    await Future<void>.delayed(Duration.zero);

    expect(repository.registeredTokens, ['refreshed-token']);
  });

  test('continues when foreground notification configuration fails', () async {
    final repository = _FakePushTokenRepository(
      configureForegroundNotificationsError: Exception('configure failed'),
    );
    addTearDown(repository.dispose);
    final container = _container(
      authStatus: AuthStatus.authenticated,
      repository: repository,
    );
    addTearDown(container.dispose);

    await container.read(pushTokenControllerProvider.future);

    expect(repository.calls, [
      'configureForegroundNotifications',
      'registerCurrentDeviceToken',
    ]);
  });

  test('continues when current device token registration fails', () async {
    final repository = _FakePushTokenRepository(
      registerCurrentDeviceTokenError: Exception('registration failed'),
    );
    addTearDown(repository.dispose);
    final container = _container(
      authStatus: AuthStatus.authenticated,
      repository: repository,
    );
    addTearDown(container.dispose);

    await container.read(pushTokenControllerProvider.future);

    expect(repository.calls, [
      'configureForegroundNotifications',
      'registerCurrentDeviceToken',
    ]);
  });

  test('reconciles the current device token after authentication', () async {
    final repository = _FakePushTokenRepository();
    addTearDown(repository.dispose);
    final container = _container(
      authStatus: AuthStatus.authenticated,
      repository: repository,
    );
    addTearDown(container.dispose);

    await container.read(pushTokenControllerProvider.future);
    repository.calls.clear();

    await container
        .read(pushTokenControllerProvider.notifier)
        .reconcileCurrentDeviceToken();

    expect(repository.calls, ['reconcileCurrentDeviceToken']);
  });

  test('contains token reconciliation failures after authentication', () async {
    final repository = _FakePushTokenRepository(
      reconcileCurrentDeviceTokenError: Exception('reconciliation failed'),
    );
    addTearDown(repository.dispose);
    final container = _container(
      authStatus: AuthStatus.authenticated,
      repository: repository,
    );
    addTearDown(container.dispose);

    await container.read(pushTokenControllerProvider.future);
    repository.calls.clear();

    await container
        .read(pushTokenControllerProvider.notifier)
        .reconcileCurrentDeviceToken();

    expect(repository.calls, ['reconcileCurrentDeviceToken']);
  });

  test(
    'does not reconcile the current device token before authentication',
    () async {
      final repository = _FakePushTokenRepository();
      addTearDown(repository.dispose);
      final container = _container(
        authStatus: AuthStatus.unauthenticated,
        repository: repository,
      );
      addTearDown(container.dispose);

      await container.read(pushTokenControllerProvider.future);
      await container
          .read(pushTokenControllerProvider.notifier)
          .reconcileCurrentDeviceToken();

      expect(repository.calls, isEmpty);
    },
  );
}

ProviderContainer _container({
  required AuthStatus authStatus,
  required PushTokenRepository repository,
}) {
  return ProviderContainer(
    overrides: [
      authControllerProvider.overrideWithBuild((ref, notifier) => authStatus),
      pushTokenRepositoryProvider.overrideWithValue(repository),
    ],
  );
}

class _FakePushTokenRepository implements PushTokenRepository {
  _FakePushTokenRepository({
    this.configureForegroundNotificationsError,
    this.registerCurrentDeviceTokenError,
    this.reconcileCurrentDeviceTokenError,
  });

  final Object? configureForegroundNotificationsError;
  final Object? registerCurrentDeviceTokenError;
  final Object? reconcileCurrentDeviceTokenError;
  Future<void> Function()? onRegister;
  final calls = <String>[];
  final registeredTokens = <String>[];
  final _tokenRefreshController = StreamController<String>.broadcast();
  final _notificationOpenController =
      StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<String> get tokenRefreshes => _tokenRefreshController.stream;

  @override
  Stream<Map<String, dynamic>> get notificationOpens =>
      _notificationOpenController.stream;

  @override
  Future<Map<String, dynamic>?> initiallyOpenedNotification() async => null;

  @override
  Future<void> configureForegroundNotifications() async {
    calls.add('configureForegroundNotifications');
    final error = configureForegroundNotificationsError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> registerCurrentDeviceToken() async {
    calls.add('registerCurrentDeviceToken');
    await onRegister?.call();
    final error = registerCurrentDeviceTokenError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> reconcileCurrentDeviceToken() async {
    calls.add('reconcileCurrentDeviceToken');
    final error = reconcileCurrentDeviceTokenError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> deactivateCurrentDeviceToken() async {
    calls.add('deactivateCurrentDeviceToken');
  }

  @override
  Future<void> registerRefreshedTokenIfAuthorized(String token) async {
    registeredTokens.add(token);
  }

  void emitTokenRefresh(String token) {
    _tokenRefreshController.add(token);
  }

  void dispose() {
    _tokenRefreshController.close();
    _notificationOpenController.close();
  }
}
