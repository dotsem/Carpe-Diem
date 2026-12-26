import 'package:carpe_diem/core/utils/focus_utils.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_hierarchy_node.dart';
import 'package:carpe_diem/features/tasks/domain/task_hierarchy_utils.dart';
import 'package:carpe_diem/features/tasks/domain/task_sort_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_schedule_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/subtask_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_hierarchy_item.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_list_components.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_list_scroll_view.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskListView extends ConsumerStatefulWidget {
  final List<Task> tasks;
  final List<Task> overdueTasks;
  final Widget Function(BuildContext, Task)? trailingBuilder;
  final void Function(BuildContext, Task, Offset, RenderBox)? onContextMenu;
  final EdgeInsets padding;
  final bool showDateGroupHeaders;
  final Widget? emptyPlaceholder;
  final bool showScheduleDate;
  final String? searchQuery;
  final String? highlightedTaskId;
  final Set<String> selectedTaskIds;
  final bool selectionMode;
  final ValueChanged<Task>? onSelectedChanged;
  final ValueChanged<Task>? onEdit;
  final bool initialDoneExpanded;
  final bool isReadOnly;
  final Map<String, FocusNode>? itemFocusNodes;
  final ValueChanged<List<String>>? onOrderedIdsChanged;
  final bool enablePlanShortcut;
  final VoidCallback? onClearSelection;
  final bool asParentContainers;
  final bool isPlanView;

  const TaskListView({
    required this.tasks,
    super.key,
    this.overdueTasks = const [],
    this.trailingBuilder,
    this.onContextMenu,
    EdgeInsets? padding,
    this.showDateGroupHeaders = true,
    this.emptyPlaceholder,
    this.showScheduleDate = false,
    this.searchQuery,
    this.highlightedTaskId,
    this.selectionMode = false,
    this.selectedTaskIds = const {},
    this.onSelectedChanged,
    this.onEdit,
    this.initialDoneExpanded = false,
    this.isReadOnly = false,
    this.itemFocusNodes,
    this.onOrderedIdsChanged,
    this.enablePlanShortcut = false,
    this.onClearSelection,
    this.asParentContainers = false,
    this.isPlanView = false,
  }) : padding = padding ?? const EdgeInsets.symmetric(vertical: 16);

  @override
  ConsumerState<TaskListView> createState() => _TaskListViewState();
}

class _TaskListViewState extends ConsumerState<TaskListView> {
  late bool _isDoneExpanded;
  final Map<String, FocusNode> _localItemFocusNodes = {};
  Map<String, FocusNode> get _itemFocusNodes =>
      widget.itemFocusNodes ?? _localItemFocusNodes;
  final List<String> _orderedItemIds = [];

  @override
  void initState() {
    super.initState();
    _isDoneExpanded = widget.initialDoneExpanded;
  }

  @override
  void didUpdateWidget(covariant TaskListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // why: removed items only release their focus node after this frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ids = {
        for (final t in widget.tasks) t.id,
        for (final t in widget.overdueTasks) t.id,
      };
      FocusUtils.pruneNodes(
        _itemFocusNodes,
        isStale: (id) => !ids.contains(id),
      );
    });
  }

  @override
  void dispose() {
    for (final node in _localItemFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _moveFocus(int delta) => FocusUtils.moveFocus(
    orderedItemIds: _orderedItemIds,
    itemFocusNodes: _itemFocusNodes,
    delta: delta,
    debugLabelPrefix: 'TaskListTask',
  );

  @override
  Widget build(BuildContext context) {
    bool isOverdue(Task t) => t.isOverdue;

    final allTasksMap = <String, Task>{};
    for (final t in widget.tasks) {
      allTasksMap[t.id] = t;
    }
    for (final t in widget.overdueTasks) {
      allTasksMap[t.id] = t;
    }

    var allTasks = allTasksMap.values.toList();
    if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
      allTasks = FuzzySearchUtils.search<Task>(
        query: widget.searchQuery!,
        items: allTasks,
        itemToString: (t) => '${t.title} ${t.description ?? ''}',
      );
    } else {
      TaskSortUtils.sortTasks(
        allTasks,
        ref.read(settingsProvider).taskPrefs,
        isPlanView: widget.isPlanView,
      );
    }

    final activeTasks = allTasks.where((t) => !t.status.isDone).toList();
    final doneCategory = allTasks.where((t) => t.status.isDone).toList();

    if (activeTasks.isEmpty && doneCategory.isEmpty) {
      return TaskListEmptyPlaceholder(
        customPlaceholder: widget.emptyPlaceholder,
      );
    }

    // why: only parent containers show counts that include tasks outside this list
    late final loadedSubtasks = widget.asParentContainers
        ? ref.watch(loadedSubtasksProvider)
        : null;
    late final collapsedParentIds = ref.watch(collapsedSubtasksProvider);

    List<TaskHierarchyNode> getHierarchyNodes(List<Task> categoryTasks) {
      if (widget.searchQuery != null && widget.searchQuery!.isNotEmpty) {
        return categoryTasks.map((t) => TaskNode(t, 0)).toList();
      }
      return TaskHierarchyUtils.buildHierarchy(
        categoryTasks,
        allTasks: loadedSubtasks,
        collapsedParentIds: collapsedParentIds,
        asParentContainers: widget.asParentContainers,
      );
    }

    final activeNodes = getHierarchyNodes(activeTasks);
    final doneNodes = getHierarchyNodes(doneCategory);
    _orderedItemIds.clear();
    for (final nodes in [activeNodes, if (_isDoneExpanded) doneNodes]) {
      _orderedItemIds.addAll(nodes.map((n) => n.task?.id).nonNulls);
    }

    if (widget.onOrderedIdsChanged != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onOrderedIdsChanged!(List.from(_orderedItemIds));
      });
    }

    var nodeIndex = 0;
    Widget buildNode(TaskHierarchyNode node, bool Function(Task) overdueFn) {
      final task = node.task;
      FocusNode? focusNode;
      var autofocus = false;

      if (task != null) {
        autofocus =
            nodeIndex == 0 &&
            widget.searchQuery == null &&
            widget.itemFocusNodes == null;
        focusNode = _itemFocusNodes.putIfAbsent(
          task.id,
          () => FocusNode(debugLabel: 'Task_${task.id}'),
        );
        nodeIndex++;
      }

      return TaskHierarchyItem(
        node: node,
        taskIsOverdue: task != null && overdueFn(task),
        showScheduleDate: task != null && widget.showScheduleDate,
        autofocus: autofocus,
        focusNode: focusNode,
        isReadOnly: widget.isReadOnly,
        isHighlighted: task != null && task.id == widget.highlightedTaskId,
        selectionMode: widget.selectionMode,
        selectedTaskIds: widget.selectedTaskIds,
        onSelectedChanged: widget.onSelectedChanged,
        onEdit: widget.onEdit,
        onContextMenu: widget.onContextMenu,
        trailingBuilder: widget.trailingBuilder,
      );
    }

    return TaskListKeyboardShortcuts(
      enablePlanShortcut: widget.enablePlanShortcut,
      onMoveNext: () => _moveFocus(1),
      onMovePrev: () => _moveFocus(-1),
      onPlanToday: () {
        final taskNotifier = ref.read(taskProvider.notifier);
        if (widget.selectedTaskIds.isNotEmpty) {
          taskNotifier
              .scheduleTasksForToday(widget.selectedTaskIds.toList())
              .then((_) {
                widget.onClearSelection?.call();
              });
        } else {
          final taskId = _getFocusedTaskId();
          if (taskId != null) taskNotifier.scheduleTasksForToday([taskId]);
        }
      },
      onPlanTomorrow: () {
        final taskNotifier = ref.read(taskProvider.notifier);
        if (widget.selectedTaskIds.isNotEmpty) {
          taskNotifier
              .scheduleTasksForTomorrow(widget.selectedTaskIds.toList())
              .then((_) {
                widget.onClearSelection?.call();
              });
        } else {
          final taskId = _getFocusedTaskId();
          if (taskId != null) {
            taskNotifier.scheduleTasksForTomorrow([taskId]);
          }
        }
      },
      child: TaskListScrollView(
        activeNodes: activeNodes,
        activeWidgets: activeNodes.map((n) => buildNode(n, isOverdue)).toList(),
        doneWidgets: doneNodes.map((n) => buildNode(n, (_) => false)).toList(),
        doneCount: doneCategory.length,
        isDoneExpanded: _isDoneExpanded,
        onToggleDone: () => setState(() => _isDoneExpanded = !_isDoneExpanded),
        selectedTaskIds: widget.selectedTaskIds,
        isReorderEnabled:
            widget.searchQuery == null || widget.searchQuery!.isEmpty,
        isPlanView: widget.isPlanView,
        padding: widget.padding,
      ),
    );
  }

  String? _getFocusedTaskId() => FocusUtils.getFocusedId(
    orderedItemIds: _orderedItemIds,
    itemFocusNodes: _itemFocusNodes,
  );
}
