import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_bootstrap_gate.dart';
import 'core/bootstrap/app_bootstrap.dart';
import 'core/presentation/widgets/app_glass_surface.dart';
import 'core/presentation/widgets/app_modal_backdrop.dart';
import 'core/presentation/layout/app_orientation_policy.dart';
import 'features/auth/application/auth_sign_out_cleanup_provider.dart';
import 'features/home_widgets/application/widget_recording_upload_dispatcher.dart';
import 'features/home_widgets/application/home_widget_recording_background_handler.dart';
import 'features/notifications/application/push_token_auth_sign_out_cleanup.dart';
import 'features/notifications/data/push_token_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(AppGlassSurface.precache());
    unawaited(AppModalGlassSurface.precache());
  });
  FirebaseMessaging.onBackgroundMessage(
    handleHomeWidgetRecordingBackgroundMessage,
  );

  runApp(
    AppOrientationPolicy(
      child: AppBootstrapGate(
        initialize: AppBootstrap.initialize,
        child: ProviderScope(
          overrides: [
            authSignOutCleanupProvider.overrideWith((ref) {
              return PushTokenAuthSignOutCleanup(
                ref.watch(pushTokenRepositoryProvider),
              );
            }),
          ],
          child: const VinscentApp(),
        ),
      ),
    ),
  );
}

@pragma('vm:entry-point')
Future<void> widgetRecordingUploadMain() {
  return runWidgetRecordingUploadDispatcher();
}
