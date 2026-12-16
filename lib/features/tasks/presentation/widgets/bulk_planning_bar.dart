import 'dart:async';

import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/presentation/widgets/bulk_action_bar.dart';
import 'package:carpe_diem/features/common/presentation/widgets/bulk_action_button.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/task_date_shortcuts.dart';
import 'package:carpe_diem/features/tasks/domain/task_selection_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/task_schedule_date_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Planning actions (schedule, edit, group, delete) for selected tasks.
class BulkPlanningBar extends ConsumerWidget {
  final List<String> selectedTaskIds;
  final List<Task> tasks;
  final VoidCallback onClearSelection;
  final Future<void> Function(List<String> taskIds, DateTime date) onSchedule;
  final VoidCallback onBulkEdit;
  final VoidCallback onBulkDelete;
  final VoidCallback? onGroupTasks;

  const BulkPlanningBar({
    required this.selectedTaskIds,
    required this.tasks,
    required this.onClearSelection,
    required this.onSchedule,
    required this.onBulkEdit,
    required this.onBulkDelete,
    super.key,
    this.onGroupTasks,
  });

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final taskIds = List<String>.of(selectedTaskIds);
    final today = DateTime.now().normalize;
    final date = await showTaskScheduleDatePicker(
      context,
      today: today,
      initialDate: today,
      maxPlanningDays: ref.read(settingsProvider).get(Settings.maxPlanningDays),
    );
    if (context.mounted && date != null) await onSchedule(taskIds, date);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (selectedTaskIds.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final selectedIds = selectedTaskIds.toSet();
    final selectedTasks = tasks.where((task) => selectedIds.contains(task.id));
    final hasMixedProjects = TaskSelectionUtils.hasMixedProjects(selectedTasks);
    final plannedDates = {
      for (final task in selectedTasks)
        if (task.scheduledDate case final date?) date.normalize,
    };
    final today = DateTime.now().normalize;
    final shortcuts = plannedDates.length > 1
        ? const <TaskDateShortcut, DateTime>{}
        : taskDateShortcuts(
            today: today,
            referenceDate: plannedDates.firstOrNull,
          );
    final isSingle = selectedTaskIds.length == 1;

    return BulkActionBar(
      label: isSingle
          ? '1 task selected'
          : '${selectedTaskIds.length} tasks selected',
      onClearSelection: onClearSelection,
      actions: [
        if (plannedDates.length > 1)
          BulkActionButton(
            icon: Icons.calendar_month_outlined,
            label: 'Replan',
            tooltip: 'Reschedule for a date',
            color: AppColors.info,
            onPressed: () => unawaited(_pickDate(context, ref)),
          ),
        for (final shortcut in shortcuts.entries)
          if (shortcut.key != TaskDateShortcut.nextDay ||
              shortcut.value != today)
            _ScheduleShortcutButton(
              shortcut: shortcut.key,
              onPressed: () => unawaited(
                onSchedule(List<String>.of(selectedTaskIds), shortcut.value),
              ),
            ),
        BulkActionButton(
          icon: Icons.edit_rounded,
          label: 'Edit',
          tooltip: isSingle ? 'Edit Task' : 'Bulk Edit',
          color: theme.colorScheme.onSurface,
          onPressed: onBulkEdit,
        ),
        if (onGroupTasks != null)
          BulkActionButton(
            icon: Icons.account_tree_outlined,
            label: 'Group',
            color: theme.colorScheme.onSurface,
            disabled: hasMixedProjects,
            tooltip: hasMixedProjects
                ? 'Cannot group tasks across different projects'
                : 'Group into parent task',
            onPressed: hasMixedProjects ? null : onGroupTasks,
          ),
        BulkActionButton(
          icon: Icons.delete_rounded,
          label: 'Delete',
          tooltip: isSingle ? 'Delete Task' : 'Bulk Delete',
          color: AppColors.error,
          onPressed: onBulkDelete,
        ),
      ],
    );
  }
}

class _ScheduleShortcutButton extends StatelessWidget {
  final TaskDateShortcut shortcut;
  final VoidCallback onPressed;

  const _ScheduleShortcutButton({
    required this.shortcut,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (shortcut) {
      TaskDateShortcut.today => ('Today', Icons.calendar_today_rounded),
      TaskDateShortcut.tomorrow => ('Tomorrow', Icons.next_plan_outlined),
      TaskDateShortcut.nextDay => ('Next Day', Icons.next_plan_outlined),
      TaskDateShortcut.nextWeek => ('Next Week', Icons.next_week_outlined),
    };
    return BulkActionButton(
      icon: icon,
      label: label,
      tooltip: 'Schedule for ${label.toLowerCase()}',
      color: AppColors.info,
      onPressed: onPressed,
    );
  }
}
