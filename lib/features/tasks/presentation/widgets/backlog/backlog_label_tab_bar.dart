import 'package:carpe_diem/core/utils/color_utils.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/labels/data/models/label.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/tasks/domain/deadline_sort.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/backlog_label_tab_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BacklogLabelTabBar extends ConsumerStatefulWidget {
  const BacklogLabelTabBar({super.key});

  @override
  ConsumerState<BacklogLabelTabBar> createState() => _BacklogLabelTabBarState();
}

class _BacklogLabelTabBarState extends ConsumerState<BacklogLabelTabBar>
    with TickerProviderStateMixin {
  TabController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _syncController(int length, int index) {
    if (_controller == null || _controller!.length != length) {
      _controller?.dispose();
      _controller = TabController(
        length: length,
        vsync: this,
        initialIndex: index.clamp(0, length - 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allLabels = ref.watch(labelProvider).labels;
    final state = ref.watch(backlogLabelTabProvider);
    final notifier = ref.read(backlogLabelTabProvider.notifier);
    final filterState = ref.watch(filterProvider);
    final filter = filterState.filter;
    final isBypassed = filterState.isBypassed;

    final labels = isBypassed
        ? allLabels
        : allLabels.where((label) {
            if (filter.labelIdsExcluded.contains(label.id)) return false;
            if (filter.labelIdsIncluded.isNotEmpty &&
                !filter.labelIdsIncluded.contains(label.id)) {
              return false;
            }
            return true;
          }).toList();

    final tabs = backlogTabs(labels, hasLabels: allLabels.isNotEmpty);
    _syncController(tabs.length, state.getIndex(tabs));

    ref.listen(backlogLabelTabProvider, (prev, next) {
      final newIndex = next.getIndex(tabs);
      if (_controller != null &&
          _controller!.index != newIndex &&
          newIndex < _controller!.length) {
        _controller!.animateTo(newIndex);
      }
    });

    final taskState = ref.watch(taskProvider);
    final projectState = ref.watch(projectProvider);
    final taskLabels = [
      for (final t in taskState.unscheduledTasks)
        (
          t,
          {
            ...t.labelIds,
            ...?(t.projectId != null
                    ? projectState.getById(t.projectId!)
                    : null)
                ?.labelIds,
          },
          effectiveDeadline(t, taskState.getById),
        ),
    ];
    final labelsById = {for (final l in labels) l.id: l};

    return TabBar(
      controller: _controller,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      tabs: [
        for (final tab in tabs)
          _BacklogTab(
            tab: tab,
            label: labelsById[tab.labelId],
            count: taskLabels
                .where((e) => tab.matches(e.$1, e.$2, e.$3))
                .length,
          ),
      ],
      onTap: (index) => notifier.select(tabs[index]),
    );
  }
}

class _BacklogTab extends StatelessWidget {
  final BacklogLabelTabState tab;
  final Label? label;
  final int count;

  const _BacklogTab({required this.tab, required this.count, this.label});

  @override
  Widget build(BuildContext context) {
    final labelColor = label?.color.themeDependentColor(context);
    return switch (tab.scope) {
      BacklogLabelTabScope.all => HorizontalTab(
        icon: const Icon(Icons.all_inbox_rounded, size: 16),
        label: 'All',
        count: count,
      ),
      BacklogLabelTabScope.deadlines => HorizontalTab(
        icon: const Icon(Icons.flag_rounded, size: 16),
        label: 'Deadlines',
        count: count,
      ),
      BacklogLabelTabScope.inbox => HorizontalTab(
        icon: const Icon(Icons.inbox_rounded, size: 16),
        label: 'Inbox',
        count: count,
      ),
      BacklogLabelTabScope.label => HorizontalTab(
        icon: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: labelColor, shape: BoxShape.circle),
        ),
        label: label?.name ?? '',
        count: count,
        accentColor: labelColor,
      ),
    };
  }
}
