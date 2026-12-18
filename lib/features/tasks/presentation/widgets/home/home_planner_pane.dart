import 'dart:async';

import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_layout.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_completion_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/home_selection_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_layout_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/context_menu/task_card_context_menu.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/dialogs/complete_parent_dialog.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_board.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_bulk_actions_bar.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomePlannerPane extends ConsumerWidget {
  final Map<String, FocusNode> itemFocusNodes;
  final ValueChanged<List<String>> onOrderedIdsChanged;
  final ValueChanged<Task> onEdit;

  /// On-screen task order, for shift-click range selection.
  final List<String> orderedIds;

  const HomePlannerPane({
    required this.itemFocusNodes,
    required this.orderedIds,
    required this.onOrderedIdsChanged,
    required this.onEdit,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final provider = ref.watch(taskProvider);
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final projectState = ref.watch(projectProvider);
    final filter = ref.watch(filterProvider).activeFilter;
    final taskLayout = ref.watch(taskLayoutProvider);
    final settings = ref.watch(settingsProvider);
    final showActiveOnly = settings.get(Settings.showActiveProjectsOnly);
    final isToday = selectedDate.isToday;

    final overdue = provider.overdueTasks.where((t) {
      final project = t.projectId != null
          ? projectState.getById(t.projectId!)
          : null;
      if (showActiveOnly && project != null && !project.isActive) return false;
      return filter.applyToTask(t, project?.labelIds ?? []);
    }).toList();

    final allTasks = provider.tasks.where((t) {
      final project = t.projectId != null
          ? projectState.getById(t.projectId!)
          : null;
      if (showActiveOnly && project != null && !project.isActive) return false;
      return filter.applyToTask(t, project?.labelIds ?? []);
    }).toList();

    final selection = ref.watch(homeSelectionProvider);
    final selectionNotifier = ref.read(homeSelectionProvider.notifier);
    void select(Task task) => selectionNotifier.toggle(
      task,
      orderedIds: orderedIds,
      allTasks: provider.allTasks,
      isShiftPressed: HardwareKeyboard.instance.isShiftPressed,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: _buildLayout(
            context,
            ref,
            taskLayout: taskLayout,
            allTasks: allTasks,
            overdue: isToday ? overdue : [],
            isToday: isToday,
            selection: selection,
            onSelect: select,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          child: TaskBulkActionsBar(
            selectedTaskIds: selection.toList(),
            tasks: provider.allTasks,
            onClearSelection: selectionNotifier.clear,
            onActionCompleted: selectionNotifier.clear,
          ),
        ),
      ],
    );
  }

  Widget _buildLayout(
    BuildContext context,
    WidgetRef ref, {
    required TaskLayout taskLayout,
    required List<Task> allTasks,
    required List<Task> overdue,
    required bool isToday,
    required Set<String> selection,
    required ValueChanged<Task> onSelect,
  }) {
    if (taskLayout == TaskLayout.kanban) {
      return KanbanBoard(
        tasks: [...overdue, ...allTasks],
        selectedTaskIds: selection,
        onSelectedChanged: onSelect,
        onBulkMove: (ranks, status) => _bulkMove(context, ref, ranks, status),
        onStatusChange: (task, status) async {
          if (status == TaskStatus.done) {
            final conflict = await ref
                .read(taskProvider.notifier)
                .checkSubtaskConflict(task);
            if (conflict != null && context.mounted) {
              unawaited(
                showDialog<void>(
                  context: context,
                  builder: (_) => CompleteParentDialog(conflict: conflict),
                ),
              );
              return;
            }
          }
          unawaited(
            ref
                .read(taskProvider.notifier)
                .updateTaskStatus(
                  task,
                  status,
                  newSortOrder: task.sortOrder,
                  newPlanSortOrder: task.planSortOrder,
                ),
          );
        },
        onContextMenu: (task, pos, box) =>
            showTaskCardContextMenu(context, ref, task, allTasks, pos, box),
        onEdit: onEdit,
        itemFocusNodes: itemFocusNodes,
        onOrderedIdsChanged: onOrderedIdsChanged,
      );
    }

    return TaskListView(
      tasks: allTasks,
      overdueTasks: overdue,
      isPlanView: true,
      selectionMode: selection.isNotEmpty,
      selectedTaskIds: selection,
      onSelectedChanged: onSelect,
      onClearSelection: ref.read(homeSelectionProvider.notifier).clear,
      onContextMenu: (ctx, task, pos, box) => showTaskCardContextMenu(
        ctx,
        ref,
        task,
        allTasks,
        pos,
        box,
        onSelect: selection.contains(task.id) ? null : () => onSelect(task),
      ),
      onOrderedIdsChanged: onOrderedIdsChanged,
      itemFocusNodes: itemFocusNodes,
      onEdit: onEdit,
      emptyPlaceholder: _buildEmptyState(context, ref, isToday),
    );
  }

  Future<void> _bulkMove(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> ranks,
    TaskStatus status,
  ) async {
    final notifier = ref.read(taskProvider.notifier);
    if (status.isDone) {
      final moved = ref
          .read(taskProvider)
          .allTasks
          .where((t) => ranks.containsKey(t.id));
      for (final task in moved) {
        final conflict = await notifier.checkSubtaskConflict(task);
        final blocks =
            conflict != null &&
            !conflict.incompleteSubtasks.every((s) => ranks.containsKey(s.id));
        if (!context.mounted) return;
        if (blocks) {
          unawaited(
            showDialog<void>(
              context: context,
              builder: (_) => CompleteParentDialog(conflict: conflict),
            ),
          );
          return;
        }
      }
    }
    await notifier.bulkMoveTasks(ranks, status, isPlanOrder: true);
    if (context.mounted) ref.read(homeSelectionProvider.notifier).clear();
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref, bool isToday) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            isToday ? 'No tasks for today' : 'No tasks scheduled',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _showAddTask(context, ref),
            child: const Text('Add your first task'),
          ),
        ],
      ),
    );
  }

  void _showAddTask(BuildContext context, WidgetRef ref) {
    context.openRightSidebar(
      AddTaskPanel(initialDate: ref.read(selectedDateProvider)),
      ref,
    );
  }
}
