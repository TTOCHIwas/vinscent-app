import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/application/app_foreground_session_controller.dart';
import '../../couple/application/couple_controller.dart';
import '../../profile/application/profile_controller.dart';
import '../data/home_letter_repository.dart';

final _letterChanges = StreamProvider.autoDispose.family<int, LetterRecipient>((
  ref,
  recipient,
) {
  var revision = 0;
  return ref
      .watch(homeLetterRepositoryProvider)
      .changes(recipient)
      .map((_) => ++revision);
});

final homeLettersProvider = FutureProvider.autoDispose<List<HomeLetter>>((
  ref,
) async {
  final couple = ref.watch(coupleControllerProvider).asData?.value;
  final userId = ref.watch(profileControllerProvider).asData?.value?.id;
  if (couple == null || !couple.isActive || userId == null) return const [];
  final recipient = (coupleId: couple.id, userId: userId);
  ref.watch(appForegroundSessionControllerProvider);
  ref.watch(_letterChanges(recipient));
  final letters = await ref
      .watch(homeLetterRepositoryProvider)
      .unread(recipient);
  if (!ref.mounted) return const [];
  final now = DateTime.now();
  final visible = letters
      .where((item) => item.expiresAt?.isAfter(now) ?? true)
      .toList();
  final deadlines =
      visible.map((item) => item.expiresAt).whereType<DateTime>().toList()
        ..sort();
  if (deadlines.isNotEmpty) {
    final timer = Timer(deadlines.first.difference(now), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return visible;
});
