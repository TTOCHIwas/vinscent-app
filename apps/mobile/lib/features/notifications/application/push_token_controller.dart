import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_status.dart';
import '../data/push_token_repository.dart';

final pushTokenControllerProvider =
    AsyncNotifierProvider<PushTokenController, void>(PushTokenController.new);

class PushTokenController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    _debugPushLog('Controller build started');

    // A previous build may resume after logout or a provider rebuild.
    var disposed = false;
    StreamSubscription<String>? subscription;
    ref.onDispose(() {
      disposed = true;
      _debugPushLog('Controller disposed');
      subscription?.cancel();
    });

    final authStatus = ref.watch(authControllerProvider);
    _debugPushLog('Auth status: $authStatus');

    if (authStatus != AuthStatus.authenticated) {
      _debugPushLog('Token registration skipped: user is not authenticated');
      return;
    }

    final repository = ref.watch(pushTokenRepositoryProvider);

    try {
      _debugPushLog('Foreground notification configuration started');
      await repository.configureForegroundNotifications();
      _debugPushLog('Foreground notification configuration completed');
    } catch (error) {
      _debugPushLog('Foreground notification configuration failed: $error');
    }

    if (disposed) return;
    try {
      _debugPushLog('Current device token registration started');
      await repository.registerCurrentDeviceToken();
      _debugPushLog('Current device token registration completed');
    } catch (error) {
      _debugPushLog('Current device token registration failed: $error');
    }

    if (disposed) return;
    subscription = repository.tokenRefreshes.listen((token) {
      if (disposed) return;
      _debugPushLog(
        'Token refresh received: prefix=${_tokenPrefix(token)}, '
        'length=${token.length}',
      );

      unawaited(
        repository
            .registerRefreshedTokenIfAuthorized(token)
            .then((_) {
              _debugPushLog('Refreshed token registration completed');
            })
            .catchError((Object error) {
              _debugPushLog('Refreshed token registration failed: $error');
            }),
      );
    });
    _debugPushLog('Token refresh listener attached');
  }

  Future<void> reconcileCurrentDeviceToken() async {
    if (ref.read(authControllerProvider) != AuthStatus.authenticated) {
      _debugPushLog('Token reconciliation skipped: user is not authenticated');
      return;
    }

    try {
      await ref.read(pushTokenRepositoryProvider).reconcileCurrentDeviceToken();
      _debugPushLog('Current device token reconciliation completed');
    } catch (error) {
      _debugPushLog('Current device token reconciliation failed: $error');
    }
  }

  String _tokenPrefix(String token) {
    if (token.length <= 12) {
      return token;
    }

    return token.substring(0, 12);
  }

  void _debugPushLog(String message) {
    if (kDebugMode) {
      debugPrint('[push] $message');
    }
  }
}
