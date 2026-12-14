// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../settings/presentation/widgets/settings_group.dart';
import '../../application/recording_slot_progress_provider.dart';
import '../../data/recording_slot_progress.dart';

class RecordingSlotProgressSection extends ConsumerWidget {
  const RecordingSlotProgressSection({super.key, required this.coupleId});

  final String coupleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = recordingSlotProgressProvider(coupleId);
    final state = ref.watch(provider);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: SettingsGroup(
        label: '함께 기록하고 슬롯 열기',
        children: state.when(
          skipLoadingOnReload: true,
          loading: () => const [_Notice('기록을 확인하고 있어요.')],
          error: (_, _) => [
            Column(
              children: [
                const _Notice('슬롯 달성 현황을 불러오지 못했어요.'),
                TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ],
          data: (progress) => [
            _Notice(
              '둘 다 카드를 남기고 그날의 질문에 답하면 하루로 세요.\n지금까지 ${progress.completedDays}일을 함께 기록했어요.',
            ),
            for (final goal in progress.milestones)
              _MilestoneRow(goal: goal, progress: progress),
            if (progress.next == null)
              const _Notice('모든 기록 목표를 달성했어요!')
            else if (progress.slotLimit == 10)
              const _Notice('슬롯 10칸이 모두 열려 있어요. 앞으로는 달성 기록만 남아요.'),
          ],
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(message, style: AppTextStyles.homeCharacterLabel),
    ),
  );
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({required this.goal, required this.progress});
  final RecordingSlotMilestone goal;
  final RecordingSlotProgress progress;

  @override
  Widget build(BuildContext context) {
    final date = goal.achievedOn;
    final isNext = goal == progress.next;
    final isFull = progress.slotLimit == 10;
    final remaining = goal.days - progress.completedDays;
    final muted = AppTextStyles.homeCharacterLabel.copyWith(
      color: AppColors.textMuted,
    );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            date != null
                ? Icons.check_circle_rounded
                : isNext
                ? Icons.flag_rounded
                : Icons.lock_outline_rounded,
            size: 22,
            color: date != null
                ? AppColors.success
                : isNext
                ? AppColors.brandAccent
                : AppColors.textMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${goal.days}일 함께 기록하기',
                  style: AppTextStyles.homeBodyMedium,
                ),
                const SizedBox(height: 4),
                if (date != null)
                  Text(
                    '${date.year}년 ${date.month}월 ${date.day}일 달성 · ${goal.granted ? '1칸 열림' : '최대 10칸 도달'}',
                    style: muted,
                  )
                else if (isNext) ...[
                  Text(
                    isFull
                        ? '목표까지 $remaining일 남았어요.'
                        : '$remaining일 더 기록하면 한 칸이 열려요.',
                    style: muted,
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: progress.completedDays / goal.days,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                    color: AppColors.brandAccent,
                    backgroundColor: AppColors.formSurface,
                    semanticsLabel: '${goal.days}일 목표 진행률',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${progress.completedDays} / ${goal.days}일',
                    style: AppTextStyles.homeCharacterLabel,
                  ),
                ] else
                  Text(isFull ? '다음 목표' : '잠김 · 달성하면 1칸 열림', style: muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
