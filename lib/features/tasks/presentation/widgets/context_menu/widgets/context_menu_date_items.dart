import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/features/common/presentation/widgets/context_menu_item_tile.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/task_date_shortcuts.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_schedule_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/cascade_schedule_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

List<PopupMenuEntry<void>> buildDateScheduleItems(
  BuildContext context,
  WidgetRef ref,
  Task task,
  VoidCallback? onAction,
) {
  final taskNotifier = ref.read(taskProvider.notifier);
  final isPlanned = task.scheduledDate != null;
  final shortcuts = taskDateShortcuts(
    today: DateTime.now(),
    referenceDate: isPlanned ? ref.read(selectedDateProvider) : null,
  );

  void scheduleTarget(DateTime targetDate) {
    final subtasks = taskNotifier.getAllSubtasks(task.id);
    final isBacklogParent = task.scheduledDate == null;
    final incompleteSubtasks = subtasks
        .where(
          (t) =>
              !t.isCompleted && !(isBacklogParent && t.scheduledDate != null),
        )
        .toList();

    if (incompleteSubtasks.isNotEmpty) {
      showDialog<void>(
        context: context,
        builder: (_) => CascadeScheduleDialog.schedule(
          parentTask: task,
          subtasks: incompleteSubtasks,
          targetDate: targetDate,
          onParentOnly: () {
            taskNotifier.scheduleTaskWithCascade(
              task,
              targetDate,
              cascadeChildren: false,
            );
            onAction?.call();
          },
          onCascadeAll: () {
            taskNotifier.scheduleTaskWithCascade(
              task,
              targetDate,
              cascadeChildren: true,
            );
            onAction?.call();
          },
        ),
      );
    } else {
      taskNotifier.scheduleTaskWithCascade(
        task,
        targetDate,
        cascadeChildren: false,
      );
      onAction?.call();
    }
  }

  return [
    for (final shortcut in shortcuts.entries)
      PopupMenuItem(
        onTap: () => scheduleTarget(shortcut.value),
        child: ContextMenuItemTile(
          leading: switch (shortcut.key) {
            TaskDateShortcut.today when isPlanned => Transform.flip(
              flipX: true,
              child: const Icon(Icons.next_plan_outlined),
            ),
            TaskDateShortcut.today => const Icon(Icons.schedule_outlined),
            TaskDateShortcut.tomorrow ||
            TaskDateShortcut.nextDay => const Icon(Icons.next_plan_outlined),
            TaskDateShortcut.nextWeek => const Icon(Icons.next_week_outlined),
          },
          title: switch (shortcut.key) {
            TaskDateShortcut.today =>
              isPlanned ? 'Reschedule for Today' : 'Schedule for Today',
            TaskDateShortcut.tomorrow =>
              isPlanned ? 'Reschedule for Tomorrow' : 'Schedule for Tomorrow',
            TaskDateShortcut.nextDay => 'Reschedule for Next Day',
            TaskDateShortcut.nextWeek => 'Reschedule for Next Week',
          },
          color: AppColors.info,
        ),
      ),
  ];
}
