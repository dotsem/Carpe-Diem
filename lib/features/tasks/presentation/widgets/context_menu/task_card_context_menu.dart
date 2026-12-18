import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/common/presentation/widgets/context_menu_item_tile.dart';
import 'package:carpe_diem/features/common/presentation/widgets/dialogs/delete_dialog.dart';
import 'package:carpe_diem/features/common/presentation/widgets/dialogs/warning_dialog.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_hierarchy_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_schedule_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/context_menu/widgets/context_menu_date_items.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/context_menu/widgets/context_menu_helpers.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/cascade_delete_dialog.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/cascade_schedule_dialog.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/group_tasks_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void showTaskCardContextMenu(
  BuildContext context,
  WidgetRef ref,
  Task task,
  List<Task> tasks,
  Offset localPosition,
  RenderBox renderBox, {
  VoidCallback? onAction,
  VoidCallback? onSelect,
}) {
  final provider = ref.read(taskProvider.notifier);
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final position = renderBox.localToGlobal(localPosition, ancestor: overlay);

  final items = <PopupMenuEntry<void>>[];

  items.add(buildTopRow(context, ref, task, tasks));

  items.addAll(buildDateScheduleItems(context, ref, task, onAction));
  items.add(const PopupMenuDivider(indent: 12, endIndent: 12));
  items.addAll(buildProgressStateItems(context, ref, task, onAction: onAction));
  items.add(const PopupMenuDivider(indent: 12, endIndent: 12));

  items.addAll([
    if (onSelect != null)
      PopupMenuItem(
        onTap: onSelect,
        child: const ContextMenuItemTile(
          leading: Icon(Icons.check_box_outlined),
          title: 'Select',
        ),
      ),
    if (task.parentId != null)
      PopupMenuItem(
        onTap: () {
          ref
              .read(taskProvider.notifier)
              .reparentTasks(taskIds: [task.id], newParentId: null);
          onAction?.call();
        },
        child: const ContextMenuItemTile(
          leading: Icon(Icons.vertical_align_top_rounded),
          title: 'Convert to standalone task',
        ),
      ),
    if (task.parentId == null) ...[
      PopupMenuItem(
        onTap: () => context.openRightSidebar(
          AddTaskPanel(
            initialDate: task.scheduledDate,
            initialProjectId: task.projectId,
            initialParentId: task.id,
          ),
        ),
        child: const ContextMenuItemTile(
          leading: Icon(Icons.add_task),
          title: 'Add subtask',
        ),
      ),
      if (!tasks.any((t) => t.parentId == task.id))
        PopupMenuItem(
          onTap: () {
            showDialog<void>(
              context: context,
              builder: (_) => GroupTasksDialog(taskIds: [task.id]),
            );
            onAction?.call();
          },
          child: const ContextMenuItemTile(
            leading: Icon(Icons.subdirectory_arrow_right),
            title: 'Move under parent...',
          ),
        ),
    ],
    PopupMenuItem(
      onTap: () => context.openRightSidebar(EditTaskPanel(task.id)),
      child: const ContextMenuItemTile(
        leading: Icon(Icons.edit),
        title: 'Edit',
      ),
    ),
    if (task.scheduledDate != null)
      PopupMenuItem(
        onTap: () => _unscheduleTask(context, task, provider, onAction),
        child: const ContextMenuItemTile(
          leading: Icon(Icons.remove_circle_outline),
          title: 'Unschedule',
          color: AppColors.warning,
        ),
      ),
    const PopupMenuDivider(indent: 12, endIndent: 12, color: AppColors.error),

    PopupMenuItem(
      onTap: () => _showDeleteTask(context, task, provider, onAction),
      child: const ContextMenuItemTile(
        leading: Icon(Icons.delete),
        title: 'Delete',
        color: AppColors.error,
      ),
    ),
  ]);

  showMenu(
    context: context,
    position: RelativeRect.fromRect(
      Rect.fromLTWH(position.dx, position.dy, 0, 0),
      Offset.zero & overlay.size,
    ),
    items: items,
  );
}

void _showDeleteTask(
  BuildContext context,
  Task task,
  TaskNotifier provider,
  VoidCallback? onAction,
) {
  final subtasks = provider.getAllSubtasks(task.id);
  if (subtasks.isNotEmpty) {
    showDialog<void>(
      context: context,
      builder: (_) => CascadeDeleteDialog(
        parentTask: task,
        subtasks: subtasks,
        onDeleteParentOnly: () {
          provider.deleteTask(task, deleteSubtasks: false);
          onAction?.call();
        },
        onDeleteAll: () {
          provider.deleteTask(task);
          onAction?.call();
        },
      ),
    );
  } else {
    showDialog<void>(
      context: context,
      builder: (_) => DeleteDialog(
        title: 'Delete Task',
        message: 'Are you sure you want to delete this task?',
        onConfirm: () {
          provider.deleteTask(task);
          onAction?.call();
        },
      ),
    );
  }
}

void _unscheduleTask(
  BuildContext context,
  Task task,
  TaskNotifier provider,
  VoidCallback? onAction,
) {
  final subtasks = provider.getAllSubtasks(task.id);
  final hasScheduledSubtasks = subtasks.any((t) => t.scheduledDate != null);

  if (hasScheduledSubtasks) {
    showDialog<void>(
      context: context,
      builder: (_) => CascadeScheduleDialog.unschedule(
        parentTask: task,
        subtasks: subtasks,
        onParentOnly: () {
          provider.unScheduleTask(
            task,
            resetStatus: task.status.isDone || task.status.isInProgress,
          );
          onAction?.call();
        },
        onCascadeAll: () {
          provider.unScheduleTask(
            task,
            resetStatus: task.status.isDone || task.status.isInProgress,
            unscheduleChildren: true,
          );
          onAction?.call();
        },
      ),
    );
    return;
  }

  void doUnschedule() {
    provider.unScheduleTask(
      task,
      resetStatus: task.status.isDone || task.status.isInProgress,
    );
    onAction?.call();
  }

  if (task.status.isDone || task.status.isInProgress) {
    showDialog<void>(
      context: context,
      builder: (_) => WarningDialog(
        title: 'Unschedule Task',
        message:
            'This task is ${task.status.name}. Are you sure you want to unschedule it?',
        warningText: 'Unschedule',
        onConfirm: doUnschedule,
      ),
    );
  } else {
    doUnschedule();
  }
}
