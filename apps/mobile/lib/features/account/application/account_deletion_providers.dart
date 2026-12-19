import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../../ai/data/ai_proactive_suggestion_store.dart';
import '../../calendar/data/calendar_cell_preview_preference_store.dart';
import '../../calendar/data/device_calendar_sync.dart';
import '../../calendar/data/public_holiday_region_preference_store.dart';
import '../../home_widgets/application/home_widget_sync_service.dart';
import '../../recordings/application/pending_recording_draft_store.dart';
import '../../auth/data/apple_auth_client.dart';
import '../../auth/data/social_auth_failure.dart';
import '../data/account_deletion_repository.dart';
import 'account_deletion_authorizer.dart';
import 'account_deletion_service.dart';
import 'account_local_data_cleanup.dart';

final accountLoginLabelProvider = Provider.autoDispose<String?>((ref) {
  if (!AppConfig.isSupabaseConfigured) return null;
  final user = Supabase.instance.client.auth.currentUser;
  final identities = user?.identities;
  if (identities != null && identities.length > 1) return null;
  return switch (user?.appMetadata['provider'] ??
      identities?.firstOrNull?.provider) {
    'apple' => 'Apple로 로그인했어요',
    'kakao' => '카카오로 로그인했어요',
    _ => null,
  };
});

final accountCurrentUserIdProvider = Provider.autoDispose<String?>((ref) {
  if (!AppConfig.isSupabaseConfigured) {
    return null;
  }
  return Supabase.instance.client.auth.currentUser?.id;
});

final accountLocalDataCleanupProvider = Provider<AccountLocalDataCleanup>((
  ref,
) {
  final homeWidgetSynchronizer = ref.watch(homeWidgetSynchronizerProvider);
  return AccountLocalDataCleanup(
    clearProactiveSuggestion: ref
        .watch(aiProactiveSuggestionStoreProvider)
        .clearForUser,
    clearCalendarPreviewPreference: ref
        .watch(calendarCellPreviewPreferenceStoreProvider)
        .clearForUser,
    clearPublicHolidayRegionPreference: ref
        .watch(publicHolidayRegionPreferenceStoreProvider)
        .clearForUser,
    clearDeviceCalendarSync: ref
        .watch(deviceCalendarSyncStoreProvider)
        .clearForUser,
    // Clear the key written by older app versions when this account is deleted.
    clearHomeFeedbackImpression: (userId) => SharedPreferencesAsync().remove(
      'vinscent.home_feedback.last_shown.$userId',
    ),
    clearPendingRecordingDrafts: ref
        .watch(pendingRecordingDraftStoreProvider)
        .clear,
    clearHomeWidgets: () => homeWidgetSynchronizer.synchronize(null),
  );
});

final accountDeletionAuthorizerProvider =
    Provider<AccountDeletionAuthorizationProvider>((ref) {
      final appleAuthClient = ref.watch(appleAuthClientProvider);
      return AccountDeletionAuthorizer(
        requiresAppleAuthorization: _currentAccountUsesApple,
        requestAppleAuthorizationCode: () async {
          try {
            return (await appleAuthClient.signIn()).authorizationCode;
          } on SocialAuthFailure catch (error) {
            throw AccountDeletionException(
              error.reason == SocialAuthFailureReason.cancelled
                  ? AccountDeletionFailureReason.reauthenticationCancelled
                  : AccountDeletionFailureReason.reauthenticationFailed,
            );
          }
        },
      );
    });

final accountDeletionExecutorProvider = Provider<AccountDeletionExecutor>((
  ref,
) {
  return AccountDeletionService(
    repository: ref.watch(accountDeletionRepositoryProvider),
    localDataCleanup: ref.watch(accountLocalDataCleanupProvider),
    clearSession: () async {
      if (!AppConfig.isSupabaseConfigured) {
        return;
      }
      await Supabase.instance.client.auth.signOut();
    },
  );
});

bool _currentAccountUsesApple() {
  if (!AppConfig.isSupabaseConfigured) {
    return false;
  }

  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) {
    return false;
  }
  if (user.identities?.any((identity) => identity.provider == 'apple') ??
      false) {
    return true;
  }

  final provider = user.appMetadata['provider'];
  if (provider == 'apple') {
    return true;
  }
  final providers = user.appMetadata['providers'];
  return providers is Iterable && providers.contains('apple');
}
