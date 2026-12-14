import '../core/presentation/navigation/app_presentation_anchor.dart';

import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/date/today_controller.dart';
import '../core/storage/image_bytes_cache.dart';
import '../core/presentation/widgets/app_keyboard_dismiss_scope.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/application/auth_status.dart';
import '../features/ai/application/ai_learning_controller.dart';
import '../features/ai/application/ai_memory_attention_controller.dart';
import '../features/calendar/application/couple_calendar_event_realtime_controller.dart';
import '../features/calendar/application/device_calendar_sync_coordinator.dart';
import '../features/couple/application/couple_controller.dart';
import '../features/characters/application/couple_character_controller.dart';
import '../features/home/application/home_letters.dart';
import '../features/home_widgets/application/home_widget_launch_coordinator.dart';
import '../features/home_widgets/application/home_widget_launch_policy.dart';
import '../features/home_widgets/application/home_widget_recording_notification_coordinator.dart';
import '../features/home_widgets/application/home_widget_sync_scheduler.dart';
import '../features/home_widgets/application/home_widget_sync_service.dart';
import '../features/home_widgets/data/home_widget_platform_store.dart';
import '../features/notifications/application/push_token_controller.dart';
import '../features/notifications/application/push_notification_route.dart';
import '../features/notifications/data/push_token_repository.dart';
import '../features/profile/application/profile_controller.dart';
import '../features/recordings/application/couple_recording_overview_controller.dart';
import '../features/safety/application/user_safety_realtime_controller.dart';
import '../features/story_loops/application/story_loop_realtime_controller.dart';
import '../features/story_loops/application/today_story_loop_summary_provider.dart';
import 'application/app_foreground_session_controller.dart';
import 'application/latest_launch_dispatcher.dart';
import 'router.dart';

class VinscentApp extends ConsumerStatefulWidget {
  const VinscentApp({super.key});

  @override
  ConsumerState<VinscentApp> createState() => _VinscentAppState();
}

class _VinscentAppState extends ConsumerState<VinscentApp>
    with WidgetsBindingObserver {
  StreamSubscription<Uri?>? _widgetClickSubscription;
  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  StreamSubscription<Map<String, dynamic>>? _notificationOpenSubscription;
  late final HomeWidgetSyncScheduler _widgetSyncScheduler;
  late final LatestLaunchDispatcher<Uri> _widgetLaunchDispatcher;
  late final LatestLaunchDispatcher<String> _notificationLaunchDispatcher;
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    _widgetSyncScheduler = HomeWidgetSyncScheduler(
      synchronize: () =>
          ref.read(homeWidgetSyncServiceProvider).synchronizeSafely(),
    );
    _widgetLaunchDispatcher = LatestLaunchDispatcher<Uri>(
      isReady: () =>
          ref.read(authControllerProvider) == AuthStatus.authenticated,
      handle: (uri) async {
        final target = await ref
            .read(homeWidgetLaunchCoordinatorProvider)
            .resolveTarget(uri);
        if (!mounted || target == null) {
          return false;
        }
        ref.read(appRouterProvider).go(target);
        return true;
      },
    );
    _notificationLaunchDispatcher = LatestLaunchDispatcher<String>(
      isReady: () =>
          ref.read(authControllerProvider) == AuthStatus.authenticated &&
          ref.read(profileControllerProvider).hasValue &&
          ref.read(coupleControllerProvider).hasValue,
      handle: (location) async {
        ref.read(appRouterProvider).go(location);
        return true;
      },
    );
    WidgetsBinding.instance.addObserver(this);
    if (_supportsPushNotifications) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_initializeNotificationLaunches());
      });
    }
    if (_supportsHomeWidgets) {
      _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen((
        message,
      ) {
        if (isHomeLetterPush(message.data)) ref.invalidate(homeLettersProvider);
        if (shouldRefreshStoryLoopForPush(message.data)) {
          ref
              .read(storyLoopRealtimeControllerProvider.notifier)
              .refreshReadModels();
        }
        if (shouldRefreshCalendarForPush(message.data)) {
          ref
              .read(coupleCalendarEventRealtimeControllerProvider.notifier)
              .refreshReadModels();
        }
        if (_isAiNotification(message.data)) {
          ref.invalidate(aiLearningControllerProvider);
          ref.invalidate(aiMemoryAttentionControllerProvider);
        }
        if (HomeWidgetRecordingNotification.tryParse(message.data) != null) {
          unawaited(_synchronizeRecordingNotification(message.data));
        } else {
          _scheduleWidgetSync();
        }
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_initializeHomeWidgets());
      });
    }
  }

  @override
  void dispose() {
    _widgetClickSubscription?.cancel();
    _foregroundMessageSubscription?.cancel();
    _notificationOpenSubscription?.cancel();
    _widgetSyncScheduler.dispose();
    _widgetLaunchDispatcher.dispose();
    _notificationLaunchDispatcher.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _initializeNotificationLaunches() async {
    final repository = ref.read(pushTokenRepositoryProvider);
    _notificationOpenSubscription = repository.notificationOpens.listen(
      _queueNotificationLaunch,
    );

    try {
      final initialData = await repository.initiallyOpenedNotification();
      if (initialData != null) {
        _queueNotificationLaunch(initialData);
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[push] Initial notification launch failed: $error');
      }
    }
  }

  void _queueNotificationLaunch(Map<String, dynamic> data) {
    if (isHomeLetterPush(data)) ref.invalidate(homeLettersProvider);
    final location = resolvePushNotificationLocation(data);
    if (location == null) {
      return;
    }

    _notificationLaunchDispatcher.enqueue(location);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      final backgroundedAt = _backgroundedAt;
      _backgroundedAt = null;
      if (backgroundedAt != null &&
          DateTime.now().difference(backgroundedAt) >=
              const Duration(minutes: 30)) {
        ref
            .read(appForegroundSessionControllerProvider.notifier)
            .beginNewSession();
      }
      ref.read(todayControllerProvider.notifier).refresh();
      ref.invalidate(coupleControllerProvider);
      ref
          .read(storyLoopRealtimeControllerProvider.notifier)
          .refreshReadModels();
      ref
          .read(coupleCalendarEventRealtimeControllerProvider.notifier)
          .refreshReadModels();
      unawaited(
        ref
            .read(deviceCalendarSyncCoordinatorProvider)
            .synchronize(reconcile: true),
      );
      ref.invalidate(aiLearningControllerProvider);
      ref.invalidate(aiMemoryAttentionControllerProvider);
      if (_supportsPushNotifications) {
        unawaited(
          ref
              .read(pushTokenControllerProvider.notifier)
              .reconcileCurrentDeviceToken(),
        );
      }
      _scheduleWidgetSync(requireRecordingVerification: true);
    }
  }

  bool _isAiNotification(Map<String, dynamic> data) {
    final eventType = data['event_type'];
    return data['type'] == 'ai_update' ||
        (eventType is String && eventType.startsWith('ai_'));
  }

  void _queueWidgetLaunch(Uri? uri) {
    if (HomeWidgetLaunchAction.fromUri(uri) == null) {
      return;
    }
    _widgetLaunchDispatcher.enqueue(uri!);
  }

  Future<void> _initializeHomeWidgets() async {
    try {
      await configureHomeWidgetPlatform();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[widget] initial platform configuration failed: $error');
      }
    }
    if (!mounted) {
      return;
    }

    final coordinator = ref.read(homeWidgetLaunchCoordinatorProvider);
    _widgetClickSubscription = coordinator.widgetClicks.listen(
      _queueWidgetLaunch,
      onError: (Object error) {
        if (kDebugMode) {
          debugPrint('[widget] launch stream failed: $error');
        }
      },
    );
    try {
      _queueWidgetLaunch(await coordinator.initiallyLaunchedFromWidget());
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[widget] initial launch lookup failed: $error');
      }
    }
    _scheduleWidgetSync(requireRecordingVerification: true);
  }

  void _scheduleWidgetSync({bool requireRecordingVerification = false}) {
    if (!_supportsHomeWidgets) {
      return;
    }
    if (requireRecordingVerification) {
      unawaited(_verifyRecordingCacheAndScheduleWidgetSync());
      return;
    }
    _widgetSyncScheduler.schedule();
  }

  Future<void> _verifyRecordingCacheAndScheduleWidgetSync() async {
    try {
      await ref
          .read(homeWidgetRecordingCacheRepositoryProvider)
          .markRefreshRequired();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[widget] recording cache verification failed: $error');
      }
    }
    if (mounted) {
      _widgetSyncScheduler.schedule();
    }
  }

  Future<void> _synchronizeRecordingNotification(
    Map<String, dynamic> data,
  ) async {
    final synchronized = await ref
        .read(homeWidgetRecordingNotificationCoordinatorProvider)
        .handleSafely(data);
    if (!synchronized && mounted) {
      _scheduleWidgetSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    ref.watch(pushTokenControllerProvider);
    ref.watch(userSafetyRealtimeControllerProvider);
    ref.watch(storyLoopRealtimeControllerProvider);
    ref.watch(coupleCalendarEventRealtimeControllerProvider);
    ref.listen(authControllerProvider, (_, next) {
      if (next != AuthStatus.authenticated) ImageBytesCache.shared.clear();
    });
    ref.listen(coupleControllerProvider, (previous, next) {
      if (next is AsyncData &&
          (previous?.value?.id != next.value?.id ||
              next.value?.canReadSharedData != true)) {
        ImageBytesCache.shared.clear();
      }
    });
    if (_supportsHomeWidgets) {
      ref.listen(authControllerProvider, (_, next) {
        if (next == AuthStatus.authenticated) {
          unawaited(_widgetLaunchDispatcher.drain());
          unawaited(_notificationLaunchDispatcher.drain());
          unawaited(
            ref
                .read(deviceCalendarSyncCoordinatorProvider)
                .synchronize(reconcile: true),
          );
        }
        _scheduleWidgetSync();
      });
      ref.listen(coupleControllerProvider, (_, next) {
        if (next.hasValue) {
          _scheduleWidgetSync();
          unawaited(_notificationLaunchDispatcher.drain());
        }
      });
      ref.listen(profileControllerProvider, (_, next) {
        if (next.hasValue) {
          _scheduleWidgetSync();
          unawaited(_notificationLaunchDispatcher.drain());
        }
      });
      ref.listen(coupleCharacterControllerProvider, (_, next) {
        if (next.hasValue) {
          _scheduleWidgetSync();
        }
      });
      ref.listen(coupleRecordingOverviewControllerProvider, (_, next) {
        if (next.hasValue) {
          _scheduleWidgetSync();
        }
      });
      ref.listen(coupleCalendarEventRevisionProvider, (_, _) {
        _scheduleWidgetSync();
      });
      ref.listen(coupleCalendarEventRemoteRevisionProvider, (_, _) {
        unawaited(
          ref
              .read(deviceCalendarSyncCoordinatorProvider)
              .synchronize(reconcile: true),
        );
      });
      ref.listen(todayStoryLoopSummaryProvider, (_, next) {
        if (next.hasValue) {
          _scheduleWidgetSync();
        }
      });
    }

    return MaterialApp.router(
      title: '단짠',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      // ignore: deprecated_member_use
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('ko')],
      routerConfig: router,
      builder: (context, child) => AppPresentationAnchorScope(
        child: AppKeyboardDismissScope(child: child ?? const SizedBox.shrink()),
      ),
    );
  }

  bool get _supportsHomeWidgets => Platform.isAndroid || Platform.isIOS;

  bool get _supportsPushNotifications => Platform.isAndroid || Platform.isIOS;
}
