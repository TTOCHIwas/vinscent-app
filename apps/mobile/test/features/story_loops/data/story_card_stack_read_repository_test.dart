import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vinscent/core/storage/signed_url_cache.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_read_repository.dart';

void main() {
  for (final transforms in [true, false]) {
    for (final detail in [false, true]) {
      test(
        '${detail ? 'detail' : 'home'} stack reads ${transforms ? 'skip URL signing' : 'retain signed URLs for legacy servers'}',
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
                    'card_id': 'card-id',
                    'preview_path': 'couple/card/preview.png',
                    'scene_data_path': 'couple/card/scene.json',
                    'submitted_at': '2026-11-30T09:00:00Z',
                    'revision': 1,
                    'position': 1,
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
            final (cardId, previewUrl) = detail
                ? await repository
                      .fetchStack(
                        date: DateTime(2026, 11, 30),
                        authorUserId: 'user-id',
                      )
                      .then(
                        (items) => (
                          items.single.card.id,
                          items.single.card.previewUrl,
                        ),
                      )
                : await repository.fetchTodayStacks().then(
                    (items) => (
                      items.single.latestCard.id,
                      items.single.latestCard.previewUrl,
                    ),
                  );
            expect(cardId, 'card-id');
            expect(
              requests.where((path) => path.contains('/rpc/')),
              hasLength(1),
            );
            expect(
              requests.where((path) => path.contains('/object/sign/')),
              hasLength(transforms ? 0 : 1),
            );
            if (transforms) {
              expect(previewUrl, isNull);
            } else {
              expect(previewUrl, contains('token=test'));
            }
          } finally {
            await client.dispose();
            await server.close(force: true);
          }
        },
      );
    }
  }
}
