import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_timer_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskStatusIndicator extends ConsumerWidget {
  final Task task;
  final bool? isChecked;
  final bool selectionMode;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onToggleAction;

  const TaskStatusIndicator({
    required this.task,
    required this.selectionMode,
    required this.onToggle,
    required this.onToggleAction,
    super.key,
    this.isChecked,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectiveIsChecked = isChecked ?? task.isCompleted;

    if (selectionMode) {
      return Tooltip(
        message: 'Select task',
        child: Checkbox(
          value: isChecked ?? false,
          onChanged: onToggle,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      );
    }

    final timerNotifier = ref.read(taskTimerProvider.notifier);
    final isPending = timerNotifier.isTaskPending(task.id);
    final reviewEnabled = ref.watch(
      settingsProvider.select((s) => s.get(Settings.reviewState)),
    );

    if (task.status.isInProgress) {
      final message = reviewEnabled
          ? 'Review task'
          : isPending
          ? 'Cancel completion'
          : 'Complete task';
      return Tooltip(
        message: message,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onToggleAction,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isPending
                    ? AppColors.accent.withValues(alpha: 0.5)
                    : AppColors.accent.withValues(alpha: 0.3),
                border: Border.all(color: AppColors.accent, width: 2),
              ),
              child: isPending
                  ? const Icon(Icons.close, size: 14, color: AppColors.accent)
                  : null,
            ),
          ),
        ),
      );
    }

    if (task.status.isReview) {
      return Tooltip(
        message: isPending ? 'Cancel completion' : 'Complete review',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onToggleAction,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isPending
                    ? AppColors.review.withValues(alpha: 0.5)
                    : AppColors.review.withValues(alpha: 0.2),
                border: Border.all(color: AppColors.review, width: 2),
              ),
              child: isPending
                  ? const Icon(Icons.close, size: 14, color: AppColors.review)
                  : const Icon(
                      Icons.rate_review_outlined,
                      size: 13,
                      color: AppColors.review,
                    ),
            ),
          ),
        ),
      );
    }

    if (task.status.isTodo) {
      return Tooltip(
        message: 'Start task',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onToggleAction,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.success.withValues(alpha: 0.1),
                border: Border.all(color: AppColors.success, width: 2),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                size: 16,
                color: AppColors.success,
              ),
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: effectiveIsChecked ? 'Reopen task' : 'Complete task',
      child: Checkbox(
        value: effectiveIsChecked,
        onChanged: (value) => onToggleAction(),
        fillColor: isPending
            ? WidgetStateProperty.all(AppColors.accent.withValues(alpha: 0.5))
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
    );
  }
}
