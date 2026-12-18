import 'dart:async';

import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/core/utils/focus_utils.dart';
import 'package:carpe_diem/core/utils/midnight_timer.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/common/presentation/widgets/screen_header.dart';
import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/filter/presentation/providers/hidden_counts_provider.dart';
import 'package:carpe_diem/features/filter/presentation/widgets/dialogs/filter_dialog.dart';
import 'package:carpe_diem/features/filter/presentation/widgets/filter_bar.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_layout.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/clock_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/home_selection_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_deadline_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_layout_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/shortcuts/home_shortcuts.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/home/home_day_selector.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/home/home_planner_pane.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/home/upcoming_deadlines.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final MidnightTimer _midnightTimer = MidnightTimer();
  final _dateFormat = DateFormat('EEEE, MMMM d');
  final List<String> _orderedItemIds = [];
  final Map<String, FocusNode> _itemFocusNodes = {};

  @override
  void initState() {
    super.initState();

    _midnightTimer.start(_handleDayChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndResetStaleDate();
      final selected = ref.read(selectedDateProvider).normalize;
      ref
          .read(taskProvider.notifier)
          .loadTasksForDate(
            selected,
            silent: ref.read(taskProvider).currentDate == selected,
          );
    });
  }

  void _checkAndResetStaleDate() {
    if (!mounted) return;
    ref.invalidate(clockProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDate = ref.read(selectedDateProvider);
    if (selectedDate.normalize.isBefore(today)) {
      ref.read(selectedDateProvider.notifier).select(now);
    }
  }

  Future<void> _handleDayChange() async {
    if (!mounted) return;

    ref.invalidate(clockProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final notifier = ref.read(taskProvider.notifier);

    // why: select first, awaiting before it re-triggers build's stale-date check
    if (ref.read(selectedDateProvider).normalize.isBefore(today)) {
      ref.read(selectedDateProvider.notifier).select(now);
    }
    await notifier.autoScheduleDeadlines();
    if (!mounted) return;
    await notifier.loadTasksForDate(ref.read(selectedDateProvider));
  }

  @override
  void dispose() {
    _midnightTimer.dispose();
    for (final node in _itemFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  DateTime get _today => DateTime.now();

  void _moveFocus(int delta) => FocusUtils.moveFocus(
    orderedItemIds: _orderedItemIds,
    itemFocusNodes: _itemFocusNodes,
    delta: delta,
    debugLabelPrefix: 'HomeTask',
  );

  @override
  Widget build(BuildContext context) {
    ref.watch(taskProvider);
    final filterState = ref.watch(filterProvider);
    final hasDeadlines = ref.watch(
      upcomingDeadlinesDateTimeProvider.select(
        (a) => a.value?.isNotEmpty ?? false,
      ),
    );
    final taskLayout = ref.watch(taskLayoutProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final isToday = selectedDate.isToday;
    final daysFromToday = selectedDate.daysFromToday;

    if (daysFromToday < 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_handleDayChange());
      });
    }

    return HomeShortcuts(
      onPrevDay: () => _changeDay(-1),
      onNextDay: () => _changeDay(1),
      onNewTask: () => _showAddTask(context),
      onToggleLayout: () =>
          ref.read(taskLayoutProvider.notifier).toggleLayout(),
      onShowFilter: () => _showFilterDialog(context),
      onMoveNext: () => _moveFocus(1),
      onMovePrev: () => _moveFocus(-1),
      onClearSelection: () => ref.read(homeSelectionProvider.notifier).clear(),
      onNavigateToToday: () {
        ref.read(selectedDateProvider.notifier).select(_today);
        ref.read(taskProvider.notifier).loadTasksForDate(_today);
      },
      child: Focus(
        autofocus: true,
        debugLabel: 'HomeScreenFocus',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScreenHeader(
              title: isToday ? 'Today' : _dateFormat.format(selectedDate),
              subtitle: isToday
                  ? _dateFormat.format(selectedDate)
                  : switch (daysFromToday) {
                      1 => '1 day from now',
                      final int d => '$d days from now',
                    },
              actions: [
                // TODO: header search (HeaderSearch) once Today gets list search, left of Add Task
                IconButton(
                  onPressed: () =>
                      ref.read(taskLayoutProvider.notifier).toggleLayout(),
                  icon: Icon(
                    taskLayout == TaskLayout.list
                        ? Icons.view_kanban
                        : Icons.view_list,
                  ),
                  tooltip: taskLayout == TaskLayout.list
                      ? 'Kanban view'
                      : 'List view',
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => _showAddTask(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Task'),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Flexible(child: HomeDaySelector()),
                if (hasDeadlines) ...const [
                  SizedBox(width: 8),
                  SizedBox(
                    height: 60,
                    child: VerticalDivider(width: 1, indent: 8, endIndent: 8),
                  ),
                  SizedBox(width: 8),
                ],
                const UpcomingDeadlines(),
              ],
            ),
            FilterBar(
              filter: filterState.filter,
              isBypassed: filterState.isBypassed,
              hiddenCount: ref.watch(hiddenTodayTasksCountProvider),
              hiddenItemType: 'tasks',
              onFilterTap: () => _showFilterDialog(context),
              onClearFilter: () =>
                  ref.read(filterProvider.notifier).clearFilter(),
            ),
            const Divider(height: 1),
            Expanded(
              child: HomePlannerPane(
                itemFocusNodes: _itemFocusNodes,
                orderedIds: _orderedItemIds,
                onOrderedIdsChanged: (ids) {
                  _orderedItemIds.clear();
                  _orderedItemIds.addAll(ids);
                },
                onEdit: (task) => _showEditTask(context, task),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _changeDay(int delta) {
    final daysRange = ref.read(daysRangeProvider);
    final selectedDate = ref.read(selectedDateProvider);
    final currentIndex = daysRange.indexWhere(
      (d) => d == selectedDate.normalize,
    );
    final nextIndex = currentIndex + delta;
    if (nextIndex >= 0 && nextIndex < daysRange.length) {
      final nextDay = daysRange[nextIndex];
      ref.read(selectedDateProvider.notifier).select(nextDay);
      ref.read(taskProvider.notifier).loadTasksForDate(nextDay);
    }
  }

  void _showAddTask(BuildContext context) {
    context.openRightSidebar(
      AddTaskPanel(initialDate: ref.read(selectedDateProvider)),
    );
  }

  void _showEditTask(BuildContext context, Task task) {
    context.openRightSidebar(EditTaskPanel(task.id));
  }

  Future<void> _showFilterDialog(BuildContext context) =>
      showFilterDialog(context, ref);
}
