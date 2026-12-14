import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';

final homeLetterRepositoryProvider = Provider<HomeLetterRepository>(
  (ref) => const SupabaseHomeLetterRepository(),
);

typedef LetterRecipient = ({String coupleId, String userId});

class HomeLetter {
  const HomeLetter({
    required this.id,
    required this.title,
    required this.body,
    required this.isReward,
    this.expiresAt,
  });

  final String id;
  final String title;
  final String body;
  final bool isReward;
  final DateTime? expiresAt;

  factory HomeLetter.fromJson(Map<String, dynamic> row) => HomeLetter(
    id: row['id'] as String,
    title: row['title'] as String,
    body: row['body'] as String,
    isReward: row['kind'] == 'recording_slot_reward',
    expiresAt: DateTime.tryParse(row['expires_at'] as String? ?? ''),
  );
}

abstract interface class HomeLetterRepository {
  Stream<void> changes(LetterRecipient recipient);
  Future<List<HomeLetter>> unread(LetterRecipient recipient);
  Future<void> markRead(String id);
}

class SupabaseHomeLetterRepository implements HomeLetterRepository {
  const SupabaseHomeLetterRepository();

  @override
  Stream<void> changes(LetterRecipient recipient) {
    if (!AppConfig.isSupabaseConfigured) return const Stream.empty();
    final client = Supabase.instance.client;
    final events = StreamController<void>();
    final channel = client.channel(
      'home-letters:${recipient.userId}:${recipient.coupleId}',
    );
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'home_letters',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_user_id',
            value: recipient.userId,
          ),
          callback: (_) {
            if (!events.isClosed) events.add(null);
          },
        )
        .subscribe((status, error) {
          if (!events.isClosed &&
              status == RealtimeSubscribeStatus.subscribed) {
            events.add(null);
          }
        });
    events.onCancel = () async {
      unawaited(events.close());
      await client.removeChannel(channel);
    };
    return events.stream;
  }

  @override
  Future<List<HomeLetter>> unread(LetterRecipient recipient) async {
    if (!AppConfig.isSupabaseConfigured) return const [];
    final data = await Supabase.instance.client
        .from('home_letters')
        .select('id,kind,title,body,expires_at')
        .eq('couple_id', recipient.coupleId)
        .eq('receiver_user_id', recipient.userId)
        .isFilter('read_at', null)
        .order('created_at', ascending: false)
        .order('id')
        .limit(50)
        .timeout(AppConfig.supabaseRpcTimeout);
    return data.map(HomeLetter.fromJson).toList(growable: false);
  }

  @override
  Future<void> markRead(String id) async {
    final result = await Supabase.instance.client
        .rpc('mark_home_letter_read', params: {'letter_id': id})
        .timeout(AppConfig.supabaseRpcTimeout);
    if (result != true) throw StateError('Letter unavailable');
  }
}
