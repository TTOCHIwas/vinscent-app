import '../../../core/config/app_config.dart';
import 'supabase_couple_recording_gateway_support.dart';

class RecordingSlotProgress {
  const RecordingSlotProgress({
    required this.completedDays,
    required this.slotLimit,
    required this.milestones,
  });

  final int completedDays;
  final int slotLimit;
  final List<RecordingSlotMilestone> milestones;

  RecordingSlotMilestone? get next =>
      milestones.where((goal) => goal.achievedOn == null).firstOrNull;

  factory RecordingSlotProgress.fromJson(
    Map<String, dynamic> json,
    String coupleId,
  ) {
    final completed = json['completed_days'] as int;
    final slots = json['slot_limit'] as int;
    final rows = json['milestones'] as List;
    if (json['couple_id'] != coupleId ||
        completed < 0 ||
        slots < 0 ||
        slots > 10 ||
        rows.isEmpty) {
      throw const FormatException('Invalid recording slot progress');
    }
    final goals = <RecordingSlotMilestone>[];
    for (final row in rows.cast<Map<String, dynamic>>()) {
      final days = row['days'] as int;
      final date = row['achieved_on'] as String?;
      final granted = row['slot_granted'] as bool?;
      if (days <= (goals.lastOrNull?.days ?? 0) ||
          (days <= completed) != (date != null) ||
          (date == null) != (granted == null)) {
        throw const FormatException('Invalid recording slot milestone');
      }
      goals.add(
        RecordingSlotMilestone(
          days: days,
          achievedOn: date == null ? null : DateTime.parse(date),
          granted: granted ?? false,
        ),
      );
    }
    return RecordingSlotProgress(
      completedDays: completed,
      slotLimit: slots,
      milestones: List.unmodifiable(goals),
    );
  }
}

class RecordingSlotMilestone {
  const RecordingSlotMilestone({
    required this.days,
    required this.achievedOn,
    required this.granted,
  });

  final int days;
  final DateTime? achievedOn;
  final bool granted;
}

class RecordingSlotProgressRepository {
  const RecordingSlotProgressRepository();

  Future<RecordingSlotProgress> fetch(String coupleId) async {
    const support = SupabaseCoupleRecordingGatewaySupport();
    support.ensureConfigured();
    final data = await support.client
        .rpc('get_recording_slot_progress')
        .timeout(AppConfig.supabaseRpcTimeout);
    return RecordingSlotProgress.fromJson(
      data as Map<String, dynamic>,
      coupleId,
    );
  }
}
