import 'package:carpe_diem/core/constants/app_motion.dart';
import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/features/projects/data/models/project.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_completion_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_timer_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/base_task_card.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/task_status_indicator.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskCard extends ConsumerStatefulWidget {
  final Task task;
  final Project? project;
  final ValueChanged<bool?> onToggle;
  final VoidCallback onTap;
  final Widget? trailing;
  final Widget Function(BuildContext context, bool isHovered)? trailingBuilder;
  final bool isOverdue;
  final bool selectionMode;
  final bool? isChecked;
  final bool useTimer;
  final bool showScheduleDate;
  final bool showStrikeThroughOnCompleted;
  final bool autofocus;
  final bool isHighlighted;
  final FocusNode? focusNode;
  final Widget? leading;

  /// Override compact mode (true = compact, false = normal, null = fallback to setting).
  final bool? compactOverride;

  /// Hides the project info, inherited labels, project color and parent breadcrumb.
  final bool hideProjectInfo;
  final bool? hideProjectGradient;
  final void Function(Offset localPosition, RenderBox renderBox)? onContextMenu;

  const TaskCard({
    required this.task,
    required this.onToggle,
    required this.onTap,
    super.key,
    this.project,
    this.trailing,
    this.trailingBuilder,
    this.isOverdue = false,
    this.selectionMode = false,
    this.showStrikeThroughOnCompleted = true,
    this.isChecked,
    this.useTimer = true,
    this.showScheduleDate = false,
    this.autofocus = false,
    this.isHighlighted = false,
    this.focusNode,
    this.leading,
    this.compactOverride,
    this.onContextMenu,
    this.hideProjectInfo = false,
    this.hideProjectGradient,
  });

  @override
  ConsumerState<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends ConsumerState<TaskCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: settings.get(Settings.taskCompletionDelay)),
    );
    _checkPending();
  }

  void _checkPending() {
    final timerNotifier = ref.read(taskTimerProvider.notifier);
    final settings = ref.read(settingsProvider);
    if (timerNotifier.isTaskPending(widget.task.id)) {
      final progress = timerNotifier.getPendingProgress(
        widget.task.id,
        settings.get(Settings.taskCompletionDelay),
      );
      if (progress < 1.0) {
        _controller.value = progress;
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleToggle(bool? value) {
    if (widget.isChecked != null || widget.selectionMode) {
      widget.onToggle(value);
      return;
    }

    final taskNotifier = ref.read(taskProvider.notifier);
    final timerNotifier = ref.read(taskTimerProvider.notifier);

    if (widget.task.status.isDone) {
      widget.onToggle(value);
    } else if (widget.task.status.isInProgress || widget.task.status.isReview) {
      final isNowPending = !timerNotifier.isTaskPending(widget.task.id);
      taskNotifier.toggleComplete(widget.task, useTimer: widget.useTimer);

      if (isNowPending && widget.useTimer) {
        _controller.value = 0;
        _controller.forward();
      } else {
        _controller.reset();
      }
    } else {
      widget.onToggle(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final timerState = ref.watch(taskTimerProvider);
    final isPending = timerState.pendingCompletions.containsKey(widget.task.id);
    final showDone =
        widget.isChecked == null && (widget.task.isCompleted || isPending);
    final settings = ref.watch(settingsProvider);

    if (isPending && !_controller.isAnimating && _controller.value < 1.0) {
      final progress = ref
          .read(taskTimerProvider.notifier)
          .getPendingProgress(
            widget.task.id,
            settings.get(Settings.taskCompletionDelay),
          );
      _controller.value = progress;
      _controller.forward();
    } else if (!isPending &&
        (_controller.isAnimating || _controller.value > 0)) {
      _controller.reset();
    }

    final isOverdue = widget.task.isOverdue;

    final isCompact =
        widget.compactOverride ?? settings.get<bool>(Settings.compactMode);
    final showDescription = settings.get(Settings.showDescriptionOnCard);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: isPending
              ? ProgressBorderPainter(
                  progress: _controller.value,
                  color: widget.task.status.isReview
                      ? AppColors.review
                      : AppColors.accent,
                  width: 3,
                )
              : null,
          child: child,
        );
      },
      child: BaseTaskCard(
        task: widget.task,
        project: widget.project,
        leading:
            widget.leading ??
            TaskStatusIndicator(
              task: widget.task,
              isChecked: widget.isChecked,
              selectionMode: widget.selectionMode,
              onToggle: widget.onToggle,
              onToggleAction: () => _handleToggle(null),
            ),
        trailing: widget.trailing,
        trailingBuilder: widget.trailingBuilder,
        isOverdue: isOverdue,
        selectionMode: widget.selectionMode,
        showDone: showDone,
        showScheduleDate: widget.showScheduleDate,
        showStrikeThroughOnCompleted: widget.showStrikeThroughOnCompleted,
        isFocused: _isFocused,
        isHighlighted: widget.isHighlighted,
        compactMode: isCompact,
        showDescriptionOnCard: showDescription,
        showHashtagInTitle: settings.get(Settings.showHashtagInTitle),
        taskGradientWidth: settings.get(Settings.taskGradientWidth),
        hideProjectInfo: widget.hideProjectInfo,
        hideProjectGradient: widget.hideProjectGradient,
        onTap: widget.onTap,
        onContextMenu: widget.onContextMenu,
        onFocusChange: (focused) {
          if (focused && mounted) {
            Scrollable.ensureVisible(
              context,
              duration: AppDurations.fast,
              curve: AppCurves.standard,
              alignment: 0.5,
            );
          }
          setState(() => _isFocused = focused);
        },
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
      ),
    );
  }
}
