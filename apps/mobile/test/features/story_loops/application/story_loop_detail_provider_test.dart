import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/couple/data/couple.dart';
import 'package:vinscent/features/story_loops/application/story_loop_detail_provider.dart';
import 'package:vinscent/features/story_loops/application/story_loop_realtime_controller.dart';
import 'package:vinscent/features/story_loops/data/story_loop_detail_state.dart';
import 'package:vinscent/features/story_loops/data/story_loop_read_repository.dart';

import '../../../support/couple_fixtures.dart';
import '../../../support/story_loop_fixtures.dart';

void main() {
  testWidgets('reuses recent dates and expires them after two minutes', (
    tester,
  ) async {
    final date = DateTime(2026, 7, 6);
    final repository = FakeStoryLoopReadRepository();
    final container = _container(
      couple: activeCouple(currentDate: date),
      repository: repository,
    );
    final provider = storyLoopDetailProvider(date);
    await container.read(provider.future);
    await tester.pump(const Duration(seconds: 30));
    await container.read(provider.future);
    expect(repository.requestedDetailDates, [date]);
    await tester.pump(const Duration(minutes: 2));
    await tester.pump();
    await container.read(provider.future);
    expect(repository.requestedDetailDates, [date, date]);
    container.dispose();
  });

  testWidgets('retains at most eight recently fetched dates', (tester) async {
    final repository = FakeStoryLoopReadRepository();
    final container = _container(
      couple: activeCouple(currentDate: DateTime(2026, 7, 31)),
      repository: repository,
    );
    addTearDown(container.dispose);
    for (var day = 1; day <= 9; day++) {
      final provider = storyLoopDetailProvider(DateTime(2026, 7, day));
      final subscription = container.listen(provider, (_, _) {});
      await container.read(provider.future);
      subscription.close();
      await tester.pump(const Duration(milliseconds: 1));
    }
    await tester.pump();
    await tester.pump();
    await container.read(storyLoopDetailProvider(DateTime(2026, 7, 9)).future);
    expect(repository.requestedDetailDates.length, 9);
    await container.read(storyLoopDetailProvider(DateTime(2026, 7, 1)).future);
    expect(repository.requestedDetailDates.length, 10);
  });

  for (final invalidation in ['explicit', 'realtime', 'couple']) {
    testWidgets('$invalidation invalidation discards retained detail', (
      tester,
    ) async {
      final date = DateTime(2026, 7, 6);
      final repository = FakeStoryLoopReadRepository();
      Couple? couple = activeCouple(currentDate: date);
      final container = ProviderContainer(
        overrides: [
          coupleControllerProvider.overrideWithBuild(
            (ref, notifier) async => couple,
          ),
          storyLoopReadRepositoryProvider.overrideWithValue(repository),
        ],
      );
      final provider = storyLoopDetailProvider(date);
      await container.read(provider.future);
      await tester.pump();
      switch (invalidation) {
        case 'explicit':
          container.invalidate(provider);
        case 'realtime':
          container.read(storyLoopReadRevisionProvider.notifier).advance();
        case 'couple':
          couple = null;
          container.invalidate(coupleControllerProvider);
      }
      final result = await container.read(provider.future);
      expect(
        repository.requestedDetailDates,
        invalidation == 'couple' ? [date] : [date, date],
      );
      if (invalidation == 'couple') {
        expect(result, isA<UnavailableStoryLoopDetailState>());
      }
      container.dispose();
    });
  }

  test('does not fetch detail before relationship start date', () async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 7, 6): sampleStoryLoopDetail()},
    );
    final container = _container(
      couple: activeCouple(
        relationshipStartDate: DateTime(2026, 7, 5),
        currentDate: DateTime(2026, 7, 6),
      ),
      repository: repository,
    );
    addTearDown(container.dispose);

    final state = await container.read(
      storyLoopDetailProvider(DateTime(2026, 7, 4)).future,
    );

    expect(state, isA<UnavailableStoryLoopDetailState>());
    expect(
      (state as UnavailableStoryLoopDetailState).reason,
      StoryLoopDetailUnavailableReason.beforeRelationshipStartDate,
    );
    expect(repository.requestedDetailDates, isEmpty);
  });

  test('does not fetch future detail', () async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 7, 6): sampleStoryLoopDetail()},
    );
    final container = _container(
      couple: activeCouple(
        relationshipStartDate: DateTime(2026, 7, 1),
        currentDate: DateTime(2026, 7, 6),
      ),
      repository: repository,
    );
    addTearDown(container.dispose);

    final state = await container.read(
      storyLoopDetailProvider(DateTime(2026, 7, 7)).future,
    );

    expect(state, isA<UnavailableStoryLoopDetailState>());
    expect(
      (state as UnavailableStoryLoopDetailState).reason,
      StoryLoopDetailUnavailableReason.futureDate,
    );
    expect(repository.requestedDetailDates, isEmpty);
  });

  test('returns empty state when repository returns no row', () async {
    final repository = FakeStoryLoopReadRepository(details: const {});
    final container = _container(
      couple: activeCouple(
        relationshipStartDate: DateTime(2026, 7, 1),
        currentDate: DateTime(2026, 7, 6),
      ),
      repository: repository,
    );
    addTearDown(container.dispose);

    final state = await container.read(
      storyLoopDetailProvider(DateTime(2026, 7, 6)).future,
    );

    expect(state, isA<EmptyStoryLoopDetailState>());
    final emptyState = state as EmptyStoryLoopDetailState;
    expect(emptyState.detail.isEmpty, isTrue);
    expect(emptyState.detail.canEditStory, isTrue);
    expect(repository.requestedDetailDates, [DateTime(2026, 7, 6)]);
  });

  test('returns loaded state when detail exists', () async {
    final repository = FakeStoryLoopReadRepository(
      details: {DateTime(2026, 7, 6): sampleStoryLoopDetail()},
    );
    final container = _container(
      couple: activeCouple(
        relationshipStartDate: DateTime(2026, 7, 1),
        currentDate: DateTime(2026, 7, 6),
      ),
      repository: repository,
    );
    addTearDown(container.dispose);

    final state = await container.read(
      storyLoopDetailProvider(DateTime(2026, 7, 6)).future,
    );

    expect(state, isA<LoadedStoryLoopDetailState>());
    final loadedState = state as LoadedStoryLoopDetailState;
    expect(loadedState.detail.question, isNotNull);
    expect(loadedState.detail.cards.length, 2);
    expect(repository.requestedDetailDates, [DateTime(2026, 7, 6)]);
  });
}

ProviderContainer _container({
  required Couple? couple,
  required StoryLoopReadRepository repository,
}) {
  return ProviderContainer(
    overrides: [
      coupleControllerProvider.overrideWithBuild(
        (ref, notifier) async => couple,
      ),
      storyLoopReadRepositoryProvider.overrideWithValue(repository),
    ],
  );
}
