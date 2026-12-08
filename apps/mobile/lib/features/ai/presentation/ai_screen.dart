import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_keyboard_accessory.dart';
import '../../../core/presentation/widgets/app_back_button.dart';
import '../../../core/presentation/widgets/app_trailing_navigation.dart';
import '../../../core/presentation/layout/app_trailing_navigation_scope.dart';
import '../../../core/presentation/layout/app_portrait_layout.dart';
import '../../../core/presentation/widgets/app_loading_indicator.dart';
import '../../../core/theme/app_text_styles.dart';
import '../application/ai_attention_state.dart';
import '../application/ai_direct_question_controller.dart';
import '../application/ai_learning_controller.dart';
import '../application/ai_memory_attention_controller.dart';
import '../data/ai_learning_dashboard.dart';
import '../../shell/application/shell_navigation_guard.dart';
import 'ai_direct_question_composer_controller.dart';
import 'widgets/ai_direct_question_keyboard_accessory.dart';
import 'widgets/ai_learning_dashboard_view.dart';
import 'widgets/ai_learning_error_message.dart';
import 'widgets/ai_tab_header.dart';

class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});

  @override
  ConsumerState<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  late final AiDirectQuestionComposerController _questionComposerController;
  String? _scheduledAttentionSignature;

  @override
  void initState() {
    super.initState();
    _questionComposerController = AiDirectQuestionComposerController();
  }

  @override
  void dispose() {
    _questionComposerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = ref.watch(aiLearningControllerProvider);
    final hasUnseenMemory = ref.watch(
      aiAttentionStateProvider.select((state) => state.hasUnseenMemory),
    );
    final progress = dashboard.value?.progress;
    final isQuestionReady =
        progress?.isEnabled == true &&
        progress?.personalizationStatus == AiPersonalizationStatus.ready;
    final remainingQuestionCount = isQuestionReady
        ? ref.watch(aiDirectQuestionControllerProvider).value?.remainingCount
        : null;
    final content = dashboard.when(
      loading: () => const Center(child: AppLoadingIndicator()),
      error: (error, stackTrace) => _AiErrorView(
        message: aiLearningErrorMessage(error),
        onRetry: () => ref.invalidate(aiLearningControllerProvider),
      ),
      data: (data) {
        _scheduleVisibleReviewAcknowledgement(data, hasUnseenMemory);
        return AiLearningDashboardView(
          dashboard: data,
          directQuestionComposerController: _questionComposerController,
          onUnlockFocusedQuestions: _unlockFocusedQuestions,
        );
      },
    );

    return Column(
      children: [
        AppTrailingNavigation(
          navigation: AppBackButton(onPressed: _returnHome),
          child: Padding(
            padding: EdgeInsets.only(
              right:
                  AppTrailingNavigationScope.maybeOf(context)
                      ?.headerTrailingClearance ??
                  0,
            ),
            child: AiTabHeader(
              onRetrospectivePressed: () => context.push('/monthly'),
              isQuestionReady: isQuestionReady,
              remainingQuestionCount: remainingQuestionCount,
              onHistoryPressed: isQuestionReady
                  ? () => context.push('/ai/ask')
                  : null,
              onMemoryPressed: isQuestionReady
                  ? () => context.push('/ai/memories')
                  : null,
              showMemoryAttention: hasUnseenMemory,
            ),
          ),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: _questionComposerController.focusNode,
            child: AppPortraitContent(child: content),
            builder: (context, child) => AppKeyboardAccessoryLayout(
              isActive: _questionComposerController.focusNode.hasFocus,
              accessory: AiDirectQuestionKeyboardAccessory(
                controller: _questionComposerController,
              ),
              child: child!,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _returnHome() async {
    if (await ref.read(shellNavigationGuardProvider).allows('/ai') && mounted) {
      context.go('/home');
    }
  }

  Future<void> _unlockFocusedQuestions() async {
    final router = GoRouter.of(context);
    try {
      await ref
          .read(aiLearningControllerProvider.notifier)
          .unlockFocusedQuestions();
      if (mounted && _isLearningRouteActive(router)) {
        router.push('/ai/focused');
      }
    } catch (error) {
      if (!mounted || !_isLearningRouteActive(router)) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(aiLearningErrorMessage(error))));
    }
  }

  bool _isLearningRouteActive(GoRouter router) =>
      router.routerDelegate.currentConfiguration.matches.isNotEmpty &&
      router.routerDelegate.currentConfiguration.last.matchedLocation == '/ai';

  void _scheduleVisibleReviewAcknowledgement(
    AiLearningDashboard dashboard,
    bool hasUnseenMemory,
  ) {
    if (!hasUnseenMemory ||
        dashboard.progress.personalizationStatus !=
            AiPersonalizationStatus.reviewing) {
      return;
    }

    final visibleMemories = dashboard.memories
        .where((memory) => memory.canConfirm)
        .take(5)
        .toList(growable: false);
    if (visibleMemories.isEmpty) {
      return;
    }

    final signature = visibleMemories
        .map(
          (memory) =>
              '${memory.id}:${memory.updatedAt.toUtc().toIso8601String()}',
        )
        .join('|');
    if (_scheduledAttentionSignature == signature) {
      return;
    }
    _scheduledAttentionSignature = signature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(
        ref
            .read(aiMemoryAttentionControllerProvider.notifier)
            .acknowledgeVisibleMemories(visibleMemories),
      );
    });
  }
}

class _AiErrorView extends StatelessWidget {
  const _AiErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.homeBody,
            ),
            const SizedBox(height: 16),
            IconButton(
              tooltip: '다시 시도',
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
