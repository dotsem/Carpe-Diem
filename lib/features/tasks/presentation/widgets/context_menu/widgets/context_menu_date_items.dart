import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/presentation/widgets/context_menu_item_tile.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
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
  List<Task> tasks,
  Offset localPosition,
  RenderBox renderBox,
  VoidCallback? onAction,
) {
  final items = <PopupMenuEntry<void>>[];
  final taskNotifier = ref.read(taskProvider.notifier);
  final selectedDate = ref.read(selectedDateProvider);
  final isSelectedDateToday = selectedDate.isToday;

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

  if (task.scheduledDate != null) {
    if (isSelectedDateToday) {
      items.add(
        PopupMenuItem(
          onTap: () =>
              scheduleTarget(DateTime.now().add(const Duration(days: 1))),
          child: const ContextMenuItemTile(
            leading: Icon(Icons.next_plan_outlined),
            title: 'Reschedule for Tomorrow',
            color: AppColors.info,
          ),
        ),
      );
      if (todayIsEndOfWorkWeek()) {
        final now = DateTime.now();
        final daysUntilMonday = (8 - now.weekday) % 7 == 0
            ? 7
            : (8 - now.weekday) % 7;
        final nextMonday = now.add(Duration(days: daysUntilMonday));

        items.add(
          PopupMenuItem(
            onTap: () => scheduleTarget(nextMonday),
            child: const ContextMenuItemTile(
              leading: Icon(Icons.next_week_outlined),
              title: 'Reschedule for Next Week',
              color: AppColors.info,
            ),
          ),
        );
      }
    } else {
      items.add(
        PopupMenuItem(
          onTap: () => scheduleTarget(DateTime.now()),
          child: ContextMenuItemTile(
            leading: Transform.flip(
              flipX: true,
              child: const Icon(Icons.next_plan_outlined),
            ),
            title: 'Reschedule for Today',
            color: AppColors.info,
          ),
        ),
      );
      items.add(
        PopupMenuItem(
          onTap: () => scheduleTarget(
            DateTime(
              selectedDate.year,
              selectedDate.month,
              selectedDate.day + 1,
            ),
          ),
          child: const ContextMenuItemTile(
            leading: Icon(Icons.next_plan_outlined),
            title: 'Reschedule for Next Day',
            color: AppColors.info,
          ),
        ),
      );
    }
  } else {
    items.addAll([
      PopupMenuItem(
        onTap: () => scheduleTarget(DateTime.now()),
        child: const ContextMenuItemTile(
          leading: Icon(Icons.schedule_outlined),
          title: 'Schedule for Today',
          color: AppColors.info,
        ),
      ),
      PopupMenuItem(
        onTap: () =>
            scheduleTarget(DateTime.now().add(const Duration(days: 1))),
        child: const ContextMenuItemTile(
          leading: Icon(Icons.next_plan_outlined),
          title: 'Schedule for Tomorrow',
          color: AppColors.info,
        ),
      ),
    ]);
  }
  return items;
}
