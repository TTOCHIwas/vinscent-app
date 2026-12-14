import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../story_loops/application/story_loop_realtime_controller.dart';
import '../data/recording_slot_progress.dart';
import 'couple_recording_overview_controller.dart';

final recordingSlotProgressProvider = FutureProvider.autoDispose
    .family<RecordingSlotProgress, String>((ref, coupleId) {
      ref.watch(storyLoopReadRevisionProvider);
      ref.watch(
        coupleRecordingOverviewControllerProvider.select(
          (state) => state.value?.slotLimit,
        ),
      );
      return const RecordingSlotProgressRepository().fetch(coupleId);
    }, retry: (_, _) => null);
