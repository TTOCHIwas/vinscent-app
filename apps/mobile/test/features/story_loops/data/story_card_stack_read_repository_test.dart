import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vinscent/core/storage/signed_url_cache.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_read_repository.dart';

void main() {
  for (final transforms in [true, false]) {
    test(
      'home stack reads ${transforms ? 'skip URL signing' : 'retain signed URLs for legacy servers'}',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final requests = <String>[];
        server.listen((request) async {
          requests.add(request.uri.path);
          await request.drain<void>();
          request.response.headers.contentType = ContentType.json;
          if (request.uri.path.contains('/rpc/')) {
            request.response.write(
              jsonEncode([
                {
                  'author_user_id': 'user-id',
                  'latest_card_id': 'card-id',
                  'latest_card_preview_path': 'couple/card/preview.png',
                  'latest_card_submitted_at': '2026-11-30T09:00:00Z',
                  'latest_card_type': 'polaroid',
                  'latest_layout_version': 2,
                  'card_count': 1,
                  'is_mine': true,
                },
              ]),
            );
          } else {
            request.response.write(
              jsonEncode([
                {
                  'path': 'couple/card/preview.png',
                  'signedURL':
                      '/object/sign/story-cards/couple/card/preview.png?token=test',
                },
              ]),
            );
          }
          await request.response.close();
        });
        final client = SupabaseClient(
          'http://127.0.0.1:${server.port}',
          'test-anon-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        );
        try {
          final repository = SupabaseStoryCardStackReadRepository(
            signedUrlCache: SignedUrlCache(),
            client: client,
            useImageTransforms: transforms,
          );
          final stacks = await repository.fetchTodayStacks().timeout(
            const Duration(seconds: 3),
          );
          expect(stacks.single.latestCard.id, 'card-id');
          expect(
            requests.where((path) => path.contains('/rpc/')),
            hasLength(1),
          );
          expect(
            requests.where((path) => path.contains('/object/sign/')),
            hasLength(transforms ? 0 : 1),
          );
          if (transforms) {
            expect(stacks.single.latestCard.previewUrl, isNull);
          } else {
            expect(stacks.single.latestCard.previewUrl, contains('token=test'));
          }
        } finally {
          await client.dispose();
          await server.close(force: true);
        }
      },
    );
  }
}
