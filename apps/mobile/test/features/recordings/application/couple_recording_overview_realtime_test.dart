import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/auth/application/auth_controller.dart';
import 'package:vinscent/features/auth/application/auth_status.dart';
import 'package:vinscent/features/couple/application/couple_controller.dart';
import 'package:vinscent/features/recordings/application/couple_recording_overview_controller.dart';
import 'package:vinscent/features/recordings/data/couple_recording.dart';
import 'package:vinscent/features/recordings/data/couple_recording_failure.dart';
import 'package:vinscent/features/recordings/data/couple_recording_overview_change_source.dart';
import 'package:vinscent/features/recordings/data/couple_recording_repository.dart';

import '../../../support/couple_fixtures.dart';

void main() {
  test('updates the moved placement without fetching the overview', () async {
    final original = _placedSlot();
    final repository = _FakeRecordingRepository()
      ..overview = _overviewWith(original)
      ..movedPlacement = _movedPlacement;
    final container = _buildContainer(
      repository: repository,
      changeSource: _FakeOverviewChangeSource(),
    );
    addTearDown(container.dispose);
    await container.read(coupleRecordingOverviewControllerProvider.future);

    await _move(container);

    final saved = container
        .read(coupleRecordingOverviewControllerProvider)
        .requireValue!
        .savedSlots
        .single;
    expect(saved.placement, same(_movedPlacement));
    expect(saved.artwork, same(original.artwork));
    expect(saved.audioUrl, original.audioUrl);
    expect(saved.slotRevision, original.slotRevision);
    expect(repository.expectedPlacementRevision, 1);
    expect(repository.fetchCount, 1);
  });

  test(
    'an overview started before a move cannot restore stale coordinates',
    () async {
      final original = _placedSlot();
      final repository = _FakeRecordingRepository()
        ..overview = _overviewWith(original)
        ..movedPlacement = _movedPlacement;
      final source = _FakeOverviewChangeSource();
      final container = _buildContainer(
        repository: repository,
        changeSource: source,
      );
      addTearDown(container.dispose);
      await container.read(coupleRecordingOverviewControllerProvider.future);
      final staleRead = Completer<void>();
      repository.fetchBarrier = staleRead;
      source.emit();
      await _waitUntil(() => repository.fetchCount == 2);

      await _move(container);
      final nextRead = Completer<void>();
      repository
        ..fetchBarrier = nextRead
        ..overview = _overviewWith(original.withPlacement(_movedPlacement));
      staleRead.complete();
      await _waitUntil(() => repository.fetchCount == 3);
      expect(
        container
            .read(coupleRecordingOverviewControllerProvider)
            .requireValue!
            .savedSlots
            .single
            .placement,
        same(_movedPlacement),
      );
      nextRead.complete();
      await _waitUntil(() => repository.completedFetchCount == 3);
    },
  );

  test(
    'a concurrent move keeps the conflict and refreshes the server position',
    () async {
      final original = _placedSlot();
      const conflict = CoupleRecordingRepositoryException(
        CoupleRecordingFailureReason.recordingPlacementConflict,
      );
      final repository = _FakeRecordingRepository()
        ..overview = _overviewWith(original)
        ..moveError = conflict;
      final container = _buildContainer(
        repository: repository,
        changeSource: _FakeOverviewChangeSource(),
      );
      addTearDown(container.dispose);
      await container.read(coupleRecordingOverviewControllerProvider.future);
      repository.overview = _overviewWith(
        original.withPlacement(_movedPlacement),
      );

      await expectLater(_move(container), throwsA(same(conflict)));
      await _waitUntil(() => repository.completedFetchCount == 2);
      expect(
        container
            .read(coupleRecordingOverviewControllerProvider)
            .requireValue!
            .savedSlots
            .single
            .placement,
        same(_movedPlacement),
      );
    },
  );

  test(
    'coalesces a burst of shared recording changes into one refresh',
    () async {
      final repository = _FakeRecordingRepository();
      final changeSource = _FakeOverviewChangeSource();
      final container = _buildContainer(
        repository: repository,
        changeSource: changeSource,
      );
      addTearDown(container.dispose);

      await container.read(coupleRecordingOverviewControllerProvider.future);
      expect(repository.fetchCount, 1);
      expect(changeSource.watchedCoupleId, 'couple-id');

      changeSource.emit();
      changeSource.emit();
      changeSource.emit();

      await _waitUntil(() => repository.fetchCount == 2);
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(repository.fetchCount, 2);
    },
  );

  test('keeps current overview visible during a realtime refresh', () async {
    final repository = _FakeRecordingRepository();
    final changeSource = _FakeOverviewChangeSource();
    final container = _buildContainer(
      repository: repository,
      changeSource: changeSource,
    );
    addTearDown(container.dispose);

    await container.read(coupleRecordingOverviewControllerProvider.future);
    final refreshBarrier = Completer<void>();
    repository.fetchBarrier = refreshBarrier;

    changeSource.emit();
    await _waitUntil(() => repository.fetchCount == 2);

    expect(
      container.read(coupleRecordingOverviewControllerProvider),
      isA<AsyncData<CoupleRecordingOverview?>>(),
    );

    refreshBarrier.complete();
    await _waitUntil(() => repository.completedFetchCount == 2);
  });

  test('replaces and disposes the realtime subscription on rebuild', () async {
    final repository = _FakeRecordingRepository();
    final changeSource = _FakeOverviewChangeSource();
    final container = _buildContainer(
      repository: repository,
      changeSource: changeSource,
    );

    await container.read(coupleRecordingOverviewControllerProvider.future);
    container.invalidate(coupleRecordingOverviewControllerProvider);
    await container.read(coupleRecordingOverviewControllerProvider.future);

    expect(changeSource.watchCount, 2);
    expect(changeSource.cancelCount, 1);

    container.dispose();
    await Future<void>.delayed(Duration.zero);

    expect(changeSource.cancelCount, 2);
  });

  test(
    'queues one follow-up refresh instead of fetching concurrently',
    () async {
      final repository = _FakeRecordingRepository();
      final changeSource = _FakeOverviewChangeSource();
      final container = _buildContainer(
        repository: repository,
        changeSource: changeSource,
      );
      addTearDown(container.dispose);

      await container.read(coupleRecordingOverviewControllerProvider.future);
      final refreshBarrier = Completer<void>();
      repository.fetchBarrier = refreshBarrier;

      changeSource.emit();
      await _waitUntil(() => repository.fetchCount == 2);
      changeSource.emit();
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(repository.fetchCount, 2);
      expect(repository.maxConcurrentFetchCount, 1);

      repository.fetchBarrier = null;
      refreshBarrier.complete();
      await _waitUntil(() => repository.fetchCount == 3);

      expect(repository.maxConcurrentFetchCount, 1);
    },
  );

  test(
    'keeps a failed initial fetch settled without automatic retries',
    () async {
      final repository = _FakeRecordingRepository()
        ..fetchError = Exception('fetch failed');
      final changeSource = _FakeOverviewChangeSource();
      final container = _buildContainer(
        repository: repository,
        changeSource: changeSource,
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        coupleRecordingOverviewControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await expectLater(
        container.read(coupleRecordingOverviewControllerProvider.future),
        throwsA(isA<Exception>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 500));

      expect(repository.fetchCount, 1);
      expect(
        container.read(coupleRecordingOverviewControllerProvider),
        isA<AsyncError<CoupleRecordingOverview?>>(),
      );
    },
  );

  test(
    'forwards a stable recording id when resuming a pending upload',
    () async {
      final repository = _FakeRecordingRepository();
      final changeSource = _FakeOverviewChangeSource();
      final container = _buildContainer(
        repository: repository,
        changeSource: changeSource,
      );
      addTearDown(container.dispose);

      await container.read(coupleRecordingOverviewControllerProvider.future);
      await container
          .read(coupleRecordingOverviewControllerProvider.notifier)
          .uploadCurrentRecording(
            couple: activeCouple(),
            audioBytes: Uint8List.fromList([1, 2, 3]),
            durationMs: 900,
            recordingId: '30000000-0000-0000-0000-000000000001',
            resumeExistingUpload: true,
          );

      expect(
        repository.uploadedRecordingId,
        '30000000-0000-0000-0000-000000000001',
      );
      expect(repository.didResumeExistingUpload, isTrue);
    },
  );
}

ProviderContainer _buildContainer({
  required _FakeRecordingRepository repository,
  required _FakeOverviewChangeSource changeSource,
}) {
  return ProviderContainer(
    overrides: [
      authControllerProvider.overrideWithBuild(
        (ref, notifier) => AuthStatus.authenticated,
      ),
      coupleControllerProvider.overrideWithBuild(
        (ref, notifier) async => activeCouple(),
      ),
      coupleRecordingRepositoryProvider.overrideWithValue(repository),
      coupleRecordingOverviewChangeSourceProvider.overrideWithValue(
        changeSource,
      ),
    ],
  );
}

Future<void> _waitUntil(bool Function() condition) async {
  final timeoutAt = DateTime.now().add(const Duration(seconds: 3));
  while (!condition() && DateTime.now().isBefore(timeoutAt)) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  expect(condition(), isTrue);
}

class _FakeOverviewChangeSource implements CoupleRecordingOverviewChangeSource {
  final List<StreamController<void>> _controllers = [];
  String? watchedCoupleId;
  int watchCount = 0;
  int cancelCount = 0;

  void emit() {
    _controllers.last.add(null);
  }

  @override
  Stream<void> watch({required String coupleId}) {
    watchedCoupleId = coupleId;
    watchCount += 1;
    final controller = StreamController<void>(
      onCancel: () {
        cancelCount += 1;
      },
    );
    _controllers.add(controller);
    return controller.stream;
  }
}

class _FakeRecordingRepository implements CoupleRecordingRepository {
  CoupleRecordingOverview overview = const CoupleRecordingOverview(
    slotLimit: 0,
    currentRecording: null,
    savedSlots: [],
  );
  CoupleRecordingSlotPlacement? movedPlacement;
  Object? moveError;
  int? expectedPlacementRevision;
  int fetchCount = 0;
  int completedFetchCount = 0;
  int activeFetchCount = 0;
  int maxConcurrentFetchCount = 0;
  Completer<void>? fetchBarrier;
  Object? fetchError;
  String? uploadedRecordingId;
  bool didResumeExistingUpload = false;

  @override
  Future<CoupleRecordingOverview> fetchOverview() async {
    fetchCount += 1;
    activeFetchCount += 1;
    if (activeFetchCount > maxConcurrentFetchCount) {
      maxConcurrentFetchCount = activeFetchCount;
    }
    final barrier = fetchBarrier;
    final snapshot = overview;
    try {
      await barrier?.future;
      if (fetchError case final error?) {
        throw error;
      }
      completedFetchCount += 1;
      return snapshot;
    } finally {
      activeFetchCount -= 1;
    }
  }

  @override
  Future<void> deleteSlot({
    required String slotId,
    required int expectedSlotRevision,
  }) async {}

  @override
  Future<void> deleteSlotPlacement({
    required String slotId,
    required int expectedPlacementRevision,
  }) async {}

  @override
  Future<Uint8List> fetchSlotArtworkDrawingData({
    required String drawingDataPath,
  }) async => Uint8List(0);

  @override
  Future<void> openNextSlot() async {}

  @override
  Future<CoupleRecordingSlotSaveResult> saveCurrentRecordingToSlot({
    required int slotIndex,
    required String title,
    required int? expectedSlotRevision,
  }) async => CoupleRecordingSlotSaveResult(
    slotId: 'slot-$slotIndex',
    slotIndex: slotIndex,
    slotRevision: expectedSlotRevision ?? 1,
  );

  @override
  Future<void> saveSlotArtwork({
    required String coupleId,
    required String slotId,
    required int expectedSlotRevision,
    required Uint8List previewBytes,
    required Uint8List drawingDataBytes,
  }) async {}

  @override
  Future<void> uploadCurrentRecording({
    required String coupleId,
    required Uint8List audioBytes,
    required int durationMs,
    String? recordingId,
    bool resumeExistingUpload = false,
  }) async {
    uploadedRecordingId = recordingId;
    didResumeExistingUpload = resumeExistingUpload;
  }

  @override
  Future<CoupleRecordingSlotPlacement?> upsertSlotPlacement({
    required String slotId,
    required double normalizedX,
    required double normalizedY,
    required int? expectedPlacementRevision,
  }) async {
    this.expectedPlacementRevision = expectedPlacementRevision;
    if (moveError case final error?) {
      throw error;
    }
    return movedPlacement;
  }
}

const _movedPlacement = CoupleRecordingSlotPlacement(
  normalizedX: .6,
  normalizedY: .4,
  revision: 2,
  zIndex: 3,
);

Future<void> _move(ProviderContainer container) => container
    .read(coupleRecordingOverviewControllerProvider.notifier)
    .upsertSlotPlacement(
      slotId: 'slot-1',
      normalizedX: .6,
      normalizedY: .4,
      expectedPlacementRevision: 1,
    );

CoupleRecordingOverview _overviewWith(CoupleRecordingSlot slot) =>
    CoupleRecordingOverview(
      slotLimit: 1,
      currentRecording: null,
      savedSlots: [slot],
    );

CoupleRecordingSlot _placedSlot() {
  final timestamp = DateTime.utc(2026, 7, 18);
  return CoupleRecordingSlot(
    slotId: 'slot-1',
    slotIndex: 1,
    title: '녹음',
    recordingId: 'recording-1',
    senderUserId: 'user-id',
    durationMs: 1000,
    recordedAt: timestamp,
    slotRevision: 4,
    createdByUserId: 'user-id',
    updatedByUserId: 'user-id',
    createdAt: timestamp,
    updatedAt: timestamp,
    audioUrl: 'https://example.test/recording',
    artwork: const CoupleRecordingSlotArtwork(
      previewPath: 'preview.png',
      previewUrl: 'https://example.test/preview.png',
      drawingDataPath: 'drawing.json',
      revision: 1,
    ),
    placement: const CoupleRecordingSlotPlacement(
      normalizedX: .2,
      normalizedY: .3,
      revision: 1,
    ),
  );
}
