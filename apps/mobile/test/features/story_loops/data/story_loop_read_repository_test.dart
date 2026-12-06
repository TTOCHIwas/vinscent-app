import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vinscent/core/config/app_config.dart';
import 'package:vinscent/core/storage/signed_url_cache.dart';
import 'package:vinscent/features/story_loops/data/story_loop_read_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'detail metadata skips signing only when storage transforms are enabled',
    () async {
      SharedPreferences.setMockInitialValues({});
      final requests = <String>[];
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
        httpClient: MockClient((request) async {
          requests.add(request.url.path);
          return http.Response(
            jsonEncode({
              'couple_id': 'couple',
              'couple_date': '2026-07-06',
              'access_mode': 'active',
              'card_count': 1,
              'first_card_id': 'card',
              'first_card_author_user_id': 'author',
              'first_card_preview_path': 'revision/preview.png',
              'first_card_scene_data_path': 'revision/scene.json',
              'first_card_submitted_at': '2026-07-06T09:00:00Z',
              'first_card_revision': 1,
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(Supabase.instance.dispose);
      final signing = _SigningCache();
      final repository = SupabaseStoryLoopReadRepository(
        signedUrlCache: signing,
      );
      final detail = await repository.fetchDetail(DateTime(2026, 7, 6));
      expect(requests, ['/rest/v1/rpc/get_story_loop_detail_v3']);
      expect(detail!.cards.single.previewPath, 'revision/preview.png');
      expect(signing.calls, AppConfig.calendarStorageImageTransforms ? 0 : 1);
      expect(
        detail.cards.single.previewUrl,
        AppConfig.calendarStorageImageTransforms
            ? isNull
            : 'https://example.test/preview.png',
      );
    },
    skip: !AppConfig.isSupabaseConfigured
        ? 'Requires test-only SUPABASE_URL and SUPABASE_ANON_KEY defines.'
        : false,
  );
}

class _SigningCache extends SignedUrlCache {
  var calls = 0;
  @override
  Future<Map<String, String>> resolve({
    required String bucketId,
    required Iterable<String> paths,
    required int expiresInSeconds,
    required SignedUrlBatchLoader loader,
  }) async {
    calls++;
    return {for (final path in paths) path: 'https://example.test/preview.png'};
  }
}
