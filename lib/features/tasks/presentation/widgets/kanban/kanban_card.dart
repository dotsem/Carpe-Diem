import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_hierarchy_node.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_completion_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/context_menu/task_card_context_menu.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_scope.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/task_card.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/task_hierarchy_indicator.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_platform_draggable.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_reorder_item.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_reorder_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class KanbanCard extends ConsumerWidget {
  final TaskNode node;
  final ProjectNotifier projectNotifier;
  final List<Task> tasks;
  final void Function(Task task, Offset localPosition, RenderBox renderBox)
  onContextMenu;
  final void Function(Task task) onEdit;
  final FocusNode? focusNode;

  const KanbanCard({
    required this.node,
    required this.projectNotifier,
    required this.tasks,
    required this.onContextMenu,
    required this.onEdit,
    super.key,
    this.focusNode,
  });

  Task get task => node.task;
  int get depth => node.depth;
  bool get isOverdue => task.isOverdue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardContent = _wrapHierarchy(
      context,
      ref,
      task,
      projectNotifier,
      isOverdue: isOverdue,
    );

    final scope = KanbanScope.maybeOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return TaskPlatformDraggable(
          task: task,
          feedbackWidth: constraints.maxWidth,
          selectedCount: scope != null && scope.movesBlock(task)
              ? scope.selection.length
              : 1,
          child: cardContent,
        );
      },
    );
  }

  Widget _wrapHierarchy(
    BuildContext context,
    WidgetRef ref,
    Task task,
    ProjectNotifier projectNotifier, {
    bool isOverdue = false,
  }) {
    final card = _buildTaskCard(
      context,
      ref,
      task,
      projectNotifier,
      isOverdue: isOverdue,
    );
    return TaskHierarchyIndicator(depth: depth, child: card);
  }

  TaskCard _buildTaskCard(
    BuildContext context,
    WidgetRef ref,
    Task task,
    ProjectNotifier projectNotifier, {
    bool isOverdue = false,
  }) {
    final taskNotifier = ref.read(taskProvider.notifier);
    final isNested = node.isBundledUnderParent;
    final scope = KanbanScope.maybeOf(context);
    final selecting = scope?.isSelecting ?? false;
    final onSelect = scope?.onSelectedChanged;
    return TaskCard(
      key: ValueKey(task.id),
      task: task,
      project: task.projectId != null
          ? projectNotifier.getById(task.projectId!)
          : null,
      hideProjectInfo: isNested,
      hideProjectGradient: false,
      isOverdue: isOverdue,
      useTimer: false,
      leading: selecting ? null : Container(),
      selectionMode: selecting,
      isChecked: selecting ? scope?.isSelected(task.id) : null,
      focusNode: focusNode,
      onToggle: selecting
          ? (_) => onSelect?.call(task)
          : (_) => taskNotifier.toggleComplete(task),
      onTap: () {
        final isModifierPressed =
            HardwareKeyboard.instance.isShiftPressed ||
            HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed;
        if ((isModifierPressed || selecting) && onSelect != null) {
          onSelect(task);
        } else {
          onEdit(task);
        }
      },
      onContextMenu: (localPosition, renderBox) => showTaskCardContextMenu(
        context,
        ref,
        task,
        tasks,
        localPosition,
        renderBox,
        onSelect: onSelect == null || (scope?.isSelected(task.id) ?? false)
            ? null
            : () => onSelect(task),
      ),
    );
  }
}

class KanbanCardItem extends StatelessWidget {
  final int index;
  final TaskReorderListSlot slotInfo;
  final TaskReorderActiveDrop? activeDrop;
  final List<TaskHierarchyNode> nodes;
  final Widget child;

  const KanbanCardItem({
    required this.index,
    required this.slotInfo,
    required this.nodes,
    required this.child,
    super.key,
    this.activeDrop,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = TaskReorderPlaceholderItem.maybeBuild(
      slotInfo: slotInfo,
      index: index,
      activeDrop: activeDrop,
    );
    if (placeholder != null) return placeholder;
    final actual = slotInfo.toOriginalIndex(index);
    final node = nodes[actual];
    return TaskReorderItem(
      key: ValueKey('kanban_${node.task?.id ?? actual}'),
      index: actual,
      visualIndex: index,
      child: child,
    );
  }
}
