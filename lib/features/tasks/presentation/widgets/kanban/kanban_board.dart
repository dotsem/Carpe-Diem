import 'package:carpe_diem/core/reorder/lexorank.dart';
import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_hierarchy_node.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/domain/reorder/task_reorder_engine.dart';
import 'package:carpe_diem/features/tasks/domain/reorder/task_reorder_utils.dart';
import 'package:carpe_diem/features/tasks/domain/task_hierarchy_utils.dart';
import 'package:carpe_diem/features/tasks/domain/task_sort_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/subtask_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/item_size_transition_builder.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_column.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class KanbanBoard extends ConsumerStatefulWidget {
  final List<Task> tasks;
  final void Function(Task task, TaskStatus status) onStatusChange;
  final void Function(Task task, Offset localPosition, RenderBox renderBox)
  onContextMenu;
  final void Function(Task task) onEdit;
  final Map<String, FocusNode>? itemFocusNodes;
  final ValueChanged<List<String>>? onOrderedIdsChanged;
  final bool isPlanView;
  final Set<String> selectedTaskIds;
  final ValueChanged<Task>? onSelectedChanged;

  /// Moves several tasks at once: task id to new rank, all to one status.
  final void Function(Map<String, String> ranks, TaskStatus status)? onBulkMove;

  const KanbanBoard({
    required this.tasks,
    required this.onStatusChange,
    required this.onContextMenu,
    required this.onEdit,
    super.key,
    this.itemFocusNodes,
    this.onOrderedIdsChanged,
    this.isPlanView = true,
    this.selectedTaskIds = const {},
    this.onSelectedChanged,
    this.onBulkMove,
  });

  @override
  ConsumerState<KanbanBoard> createState() => _KanbanBoardState();
}

class _KanbanBoardState extends ConsumerState<KanbanBoard> {
  final ScrollController _scrollController = ScrollController();
  bool _forceExpanded = false;
  bool _isDraggingOver = false;
  bool _isTransitioning = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<Task> _visibleSelection(List<List<Task>> columns) {
    if (widget.selectedTaskIds.isEmpty) return const [];
    final allTasks = {
      for (final t in ref.watch(taskProvider).allTasks) t.id: t,
    };
    final collapsed = ref.watch(collapsedSubtasksProvider);
    return [
      for (final column in columns)
        ...TaskHierarchyUtils.buildHierarchy(
              column,
              allTasks: allTasks,
              collapsedParentIds: collapsed,
            )
            .whereType<TaskNode>()
            .map((n) => n.task)
            .where((t) => widget.selectedTaskIds.contains(t.id)),
    ];
  }

  void _dropBlock(
    List<Task> selection,
    List<Task> target,
    Task dragged,
    TaskStatus status,
    String? anchor,
  ) {
    final movedIds = {for (final t in selection) t.id};
    final remaining = target.where((t) => !movedIds.contains(t.id)).toList();
    String? rankAt(List<Task> list, int i) =>
        TaskReorderEngine.getEffectiveRank(
          list,
          i,
          isPlanView: widget.isPlanView,
        );
    final ranks = TaskReorderUtils.blockRanks(
      existingRanks: [
        for (var i = 0; i < remaining.length; i++) ?rankAt(remaining, i),
      ],
      anchor: anchor ?? rankAt([dragged], 0) ?? LexoRank.defaultRank,
      count: selection.length,
    );
    widget.onBulkMove?.call({
      for (var i = 0; i < selection.length; i++) selection[i].id: ranks[i],
    }, status);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = List<Task>.from(widget.tasks);
    final settings = ref.watch(settingsProvider);
    TaskSortUtils.sortTasks(
      tasks,
      settings.taskPrefs,
      isPlanView: widget.isPlanView,
    );

    final todo = tasks.where((t) => t.status.isTodo).toList();
    final inProgress = tasks
        .where(
          (t) =>
              t.status.isInProgress ||
              (!settings.get(Settings.reviewState) && t.status.isReview),
        )
        .toList();
    final review = tasks.where((t) => t.status.isReview).toList();
    final done = tasks.where((t) => t.status.isDone).toList();

    if (widget.onOrderedIdsChanged != null) {
      final taskState = ref.watch(taskProvider);
      final allAvailableTasks = {for (final t in taskState.tasks) t.id: t}
        ..addAll({for (final t in taskState.overdueTasks) t.id: t})
        ..addAll({for (final t in taskState.unscheduledTasks) t.id: t});

      List<String> getFlatIds(List<Task> categoryTasks) {
        final flattened = TaskHierarchyUtils.buildHierarchy(
          categoryTasks,
          allTasks: allAvailableTasks,
        );
        return flattened.whereType<TaskNode>().map((n) => n.task.id).toList();
      }

      final orderedIds = [
        ...getFlatIds(todo),
        ...getFlatIds(inProgress),
        if (settings.get(Settings.reviewState)) ...getFlatIds(review),
      ];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onOrderedIdsChanged!(orderedIds);
      });
    }

    final selection = _visibleSelection([
      todo,
      inProgress,
      if (settings.get(Settings.reviewState)) review,
      done,
    ]);

    return KanbanScope(
      selection: selection,
      onSelectedChanged: widget.onSelectedChanged,
      onBlockDrop: widget.onBulkMove == null
          ? null
          : (dragged, status, anchor) => _dropBlock(
              selection,
              switch (status) {
                TaskStatus.todo => todo,
                TaskStatus.inProgress => inProgress,
                TaskStatus.review => review,
                TaskStatus.done => done,
              },
              dragged,
              status,
              anchor,
            ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 800;
          final isExpanded = !isNarrow || _forceExpanded || _isDraggingOver;

          final columnCount = settings.get(Settings.reviewState) ? 4 : 3;
          const columnSpacing = 8.0;
          const narrowColumnWidth = 24.0;

          final standardColumnWidth =
              (constraints.maxWidth - columnSpacing * (columnCount - 1)) /
              columnCount;
          final responsiveColumnWidth = isNarrow
              ? (constraints.maxWidth - columnSpacing * (columnCount - 1)) /
                        (columnCount - 1) -
                    narrowColumnWidth / (columnCount - 1)
              : standardColumnWidth;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: SingleChildScrollView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: responsiveColumnWidth,
                    child: KanbanColumn(
                      title: 'Todo',
                      titleColor: Theme.of(context).colorScheme.onSurface,
                      tasks: todo,
                      acceptedStatus: TaskStatus.todo,
                      onStatusChange: widget.onStatusChange,
                      onContextMenu: widget.onContextMenu,
                      onEdit: widget.onEdit,
                      isPlanView: widget.isPlanView,
                    ),
                  ),
                  const SizedBox(width: columnSpacing),
                  SizedBox(
                    width: responsiveColumnWidth,
                    child: KanbanColumn(
                      title: 'In Progress',
                      titleColor: AppColors.accent,
                      tasks: inProgress,
                      acceptedStatus: TaskStatus.inProgress,
                      onStatusChange: widget.onStatusChange,
                      onContextMenu: widget.onContextMenu,
                      onEdit: widget.onEdit,
                      isPlanView: widget.isPlanView,
                    ),
                  ),
                  const SizedBox(width: columnSpacing),
                  if (settings.get(Settings.reviewState)) ...[
                    SizedBox(
                      width: responsiveColumnWidth,
                      child: KanbanColumn(
                        title: 'Review',
                        titleColor: AppColors.review,
                        tasks: review,
                        acceptedStatus: TaskStatus.review,
                        onStatusChange: widget.onStatusChange,
                        onContextMenu: widget.onContextMenu,
                        onEdit: widget.onEdit,
                        isPlanView: widget.isPlanView,
                      ),
                    ),
                    const SizedBox(width: columnSpacing),
                  ],
                  ItemSizeTransitionBuilder(
                    isExpanded: isExpanded,
                    width: responsiveColumnWidth,
                    isNarrow: isNarrow,
                    narrowWidth: narrowColumnWidth,
                    doneTasks: done,
                    onStatusChange: widget.onStatusChange,
                    onContextMenu: widget.onContextMenu,
                    onEdit: widget.onEdit,
                    itemFocusNodes: widget.itemFocusNodes,
                    scrollController: _scrollController,
                    forceExpanded: _forceExpanded,
                    isDraggingOver: _isDraggingOver,
                    isTransitioning: _isTransitioning,
                    onToggle: () {
                      setState(() {
                        _forceExpanded = !_forceExpanded;
                        _isTransitioning = true;
                      });
                    },
                    onDragEntering: () {
                      setState(() {
                        _isDraggingOver = true;
                        _isTransitioning = true;
                      });
                    },
                    onDragExiting: () =>
                        setState(() => _isDraggingOver = false),
                    isPlanView: widget.isPlanView,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
