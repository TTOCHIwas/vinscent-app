import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/couple/data/couple.dart';
import 'package:vinscent/features/story_loops/application/today_story_card_stacks_provider.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_item.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_preview.dart';
import 'package:vinscent/features/story_loops/data/story_card_stack_read_repository.dart';

import '../../../support/couple_fixtures.dart';

void main() {
  testWidgets(
    'detail metadata refreshes on reopening and clears when couple access changes',
    (tester) async {
      final repository = _Stacks();
      Couple? couple = activeCouple();
      final container = ProviderContainer(
        overrides: [
          coupleControllerProvider.overrideWithBuild(
            (ref, notifier) async => couple,
          ),
          storyCardStackReadRepositoryProvider.overrideWithValue(repository),
        ],
      );
      final provider = storyCardStackProvider(
        StoryCardStackRequest(
          date: DateTime(2026, 11, 30),
          authorUserId: 'user-id',
        ),
      );
      var subscription = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      subscription.close();
      await tester.pump(const Duration(seconds: 30));
      subscription = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      expect(repository.detailCalls, 2);
      couple = null;
      container.invalidate(coupleControllerProvider);
      expect(await container.read(provider.future), isEmpty);
      expect(repository.detailCalls, 2);
      subscription.close();
      container.dispose();
      await tester.pump();
    },
  );
  testWidgets(
    'returning to home reuses loaded stacks until the idle cache expires',
    (tester) async {
      final repository = _Stacks();
      final container = ProviderContainer(
        overrides: [
          coupleControllerProvider.overrideWithBuild(
            (ref, notifier) async => activeCouple(),
          ),
          storyCardStackReadRepositoryProvider.overrideWithValue(repository),
        ],
      );
      var subscription = container.listen(
        todayStoryCardStacksProvider,
        (_, _) {},
      );
      final first = await container.read(todayStoryCardStacksProvider.future);
      subscription.close();
      await tester.pump(const Duration(seconds: 30));
      subscription = container.listen(todayStoryCardStacksProvider, (_, _) {});
      expect(
        container.read(todayStoryCardStacksProvider).requireValue,
        same(first),
      );
      expect(repository.calls, 1);
      subscription.close();
      await tester.pump(const Duration(minutes: 2));
      await tester.pump();
      subscription = container.listen(todayStoryCardStacksProvider, (_, _) {});
      await container.read(todayStoryCardStacksProvider.future);
      expect(repository.calls, 2);
      subscription.close();
      container.dispose();
      await tester.pump();
    },
  );

  testWidgets('couple invalidation clears cached shared cards before reuse', (
    tester,
  ) async {
    final repository = _Stacks();
    Couple? couple = activeCouple();
    final container = ProviderContainer(
      overrides: [
        coupleControllerProvider.overrideWithBuild(
          (ref, notifier) async => couple,
        ),
        storyCardStackReadRepositoryProvider.overrideWithValue(repository),
      ],
    );
    final subscription = container.listen(
      todayStoryCardStacksProvider,
      (_, _) {},
    );
    expect(
      await container.read(todayStoryCardStacksProvider.future),
      isNotNull,
    );
    couple = null;
    container.invalidate(coupleControllerProvider);
    expect(await container.read(todayStoryCardStacksProvider.future), isNull);
    expect(repository.calls, 1);
    subscription.close();
    container.dispose();
    await tester.pump();
  });
}

class _Stacks implements StoryCardStackReadRepository {
  int calls = 0;
  int detailCalls = 0;
  @override
  Future<List<StoryCardStackPreview>> fetchTodayStacks() async {
    calls++;
    return const [];
  }

  @override
  Future<List<StoryCardStackItem>> fetchStack({
    required DateTime date,
    required String authorUserId,
  }) async {
    detailCalls++;
    return const [];
  }
}
