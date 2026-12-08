import 'dart:math' as math;

import 'package:carpe_diem/core/layout/content_inset.dart';
import 'package:carpe_diem/features/filter/data/models/task_filter.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_hierarchy_node.dart';
import 'package:carpe_diem/features/tasks/domain/deadline_sort.dart';
import 'package:carpe_diem/features/tasks/domain/task_hierarchy_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_reorder_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/backlog_label_tab_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/subtask_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_drag_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/backlog/backlog_draggable_item.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/backlog/backlog_empty_placeholder.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_empty_space_drop_zone.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_reorder_corridor.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_reorder_item.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_reorder_scope.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BacklogList extends ConsumerStatefulWidget {
  final String searchQuery;
  final List<String> selectedTaskIds;
  final ValueChanged<Task> onSelectedChanged;
  final ValueChanged<Task> onEdit;
  final Map<String, FocusNode> itemFocusNodes;
  final ValueChanged<List<String>> onOrderedIdsChanged;
  final Widget Function(BuildContext, Task)? trailingBuilder;
  final String? highlightedTaskId;

  const BacklogList({
    required this.searchQuery,
    required this.selectedTaskIds,
    required this.onSelectedChanged,
    required this.onEdit,
    required this.itemFocusNodes,
    required this.onOrderedIdsChanged,
    super.key,
    this.trailingBuilder,
    this.highlightedTaskId,
  });

  @override
  ConsumerState<BacklogList> createState() => _BacklogListState();
}

class _BacklogListState extends ConsumerState<BacklogList> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool _isFiltering(TaskFilter filter, BacklogLabelTabState labelTab) =>
      widget.searchQuery.isNotEmpty ||
      !filter.isEmpty ||
      labelTab.scope != BacklogLabelTabScope.all;

  void _handleDrop(Task task, int newIndex, List<TaskHierarchyNode> nodes) {
    TaskReorderActions.dispatchReorder(
      notifier: ref.read(taskProvider.notifier),
      nodes: nodes,
      draggedTask: task,
      newIndex: newIndex,
      selectedTaskIds: widget.selectedTaskIds.toSet(),
      prefs: ref.read(settingsProvider).taskPrefs,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = ref.watch(taskProvider);
    final projectState = ref.watch(projectProvider);
    final filter = ref.watch(filterProvider).activeFilter;
    final labelTab = ref.watch(backlogLabelTabProvider);
    DateTime? deadlineOf(Task t) => effectiveDeadline(t, provider.getById);

    var allTasks = provider.unscheduledTasks.where((t) {
      final project = t.projectId != null
          ? projectState.getById(t.projectId!)
          : null;
      final combinedLabels = {...t.labelIds, ...?project?.labelIds};
      if (!labelTab.matches(t, combinedLabels, deadlineOf(t))) return false;

      return filter.applyToTask(t, project?.labelIds ?? []);
    }).toList();

    if (widget.searchQuery.isNotEmpty) {
      allTasks = FuzzySearchUtils.search<Task>(
        query: widget.searchQuery,
        items: allTasks,
        itemToString: (t) => '${t.title} ${t.description ?? ''}',
        threshold: 0.3,
      );
    }

    final activeTasks = allTasks.where((t) => !t.isCompleted).toList();
    final completedTasks = allTasks.where((t) => t.isCompleted).toList();

    if (activeTasks.isEmpty && completedTasks.isEmpty) {
      widget.onOrderedIdsChanged([]);
      return BacklogEmptyPlaceholder(
        isFiltering: _isFiltering(filter, labelTab),
        onClearFilter: () {
          ref.read(filterProvider.notifier).clearFilter();
          ref.read(backlogLabelTabProvider.notifier).selectAll();
        },
      );
    }

    final allAvailableTasks = {for (final t in provider.tasks) t.id: t}
      ..addAll({for (final t in provider.overdueTasks) t.id: t})
      ..addAll({for (final t in provider.unscheduledTasks) t.id: t});

    final collapsedParentIds = ref.watch(collapsedSubtasksProvider);
    final isDeadlineTab = labelTab.scope == BacklogLabelTabScope.deadlines;
    final activeHierarchical = TaskHierarchyUtils.buildHierarchy(
      isDeadlineTab ? sortByDeadline(deadlineOf, activeTasks) : activeTasks,
      allTasks: allAvailableTasks,
      collapsedParentIds: collapsedParentIds,
      asParentContainers: true,
      detachedIds: isDeadlineTab
          ? detachedSubtaskIds(activeTasks, provider.getById)
          : const {},
    );
    final completedHierarchical = TaskHierarchyUtils.buildHierarchy(
      completedTasks,
      allTasks: allAvailableTasks,
      collapsedParentIds: collapsedParentIds,
      asParentContainers: true,
    );

    final orderedIds = [
      ...activeHierarchical,
      ...completedHierarchical,
    ].map((n) => n.task?.id).whereType<String>().toList();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onOrderedIdsChanged(orderedIds);
    });

    return TaskReorderScope(
      nodes: activeHierarchical,
      onDrop: (task, index) => _handleDrop(task, index, activeHierarchical),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return TaskReorderCorridor(
            scrollController: _scrollController,
            nodes: activeHierarchical,
            padding: const EdgeInsets.symmetric(vertical: 16),
            onDrop: (task, index) =>
                _handleDrop(task, index, activeHierarchical),
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: contentSideInset(constraints.maxWidth),
                  ),
                  sliver: Builder(
                    builder: (context) {
                      final scope = TaskReorderScope.of(context);
                      return ValueListenableBuilder<TaskReorderActiveDrop?>(
                        valueListenable: scope!.activeDropNotifier,
                        builder: (context, activeDrop, _) {
                          final slotInfo = TaskReorderListSlot.forNodes(
                            nodes: activeHierarchical,
                            activeDrop: activeDrop,
                            draggedTaskId: ref
                                .watch(taskDragProvider)
                                .draggedTaskId,
                          );
                          return SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final placeholder =
                                    TaskReorderPlaceholderItem.maybeBuild(
                                      slotInfo: slotInfo,
                                      index: index,
                                      activeDrop: activeDrop,
                                    );
                                if (placeholder != null) return placeholder;
                                final actualIndex = slotInfo.toOriginalIndex(
                                  index,
                                );
                                final node = activeHierarchical[actualIndex];
                                return BacklogDraggableItem(
                                  key: ValueKey(
                                    'backlog_${node.task?.id ?? actualIndex}',
                                  ),
                                  node: node,
                                  index: actualIndex,
                                  visualIndex: index,
                                  isDraggable: !isDeadlineTab,
                                  allTasks: allTasks,
                                  selectedTaskIds: widget.selectedTaskIds,
                                  highlightedTaskId: widget.highlightedTaskId,
                                  itemFocusNodes: widget.itemFocusNodes,
                                  onSelectedChanged: widget.onSelectedChanged,
                                  onEdit: widget.onEdit,
                                  trailingBuilder: widget.trailingBuilder,
                                  maxWidth: math.min(
                                    constraints.maxWidth,
                                    maxContentWidth,
                                  ),
                                );
                              },
                              childCount: slotInfo.totalCount,
                              findChildIndexCallback: (k) =>
                                  slotInfo.findChildIndex(
                                    k,
                                    prefix: 'backlog_',
                                    nodes: activeHierarchical,
                                  ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: TaskEmptySpaceDropZone(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
