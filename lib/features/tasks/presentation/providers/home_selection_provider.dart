import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/task_selection_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_layout_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selected task ids on the home page. Selection mode is on while non-empty.
///
/// Clears itself when the planner date or the layout changes.
class HomeSelectionNotifier extends Notifier<Set<String>> {
  String? _anchorId;

  @override
  Set<String> build() {
    ref
      ..listen(selectedDateProvider, (_, _) => clear())
      ..listen(taskLayoutProvider, (_, _) => clear());
    return const {};
  }

  // TODO: start selection with long-press once touch platforms are a target
  /// Toggles [task], or selects the range from the last toggled task when
  /// [isShiftPressed]. [orderedIds] is the on-screen order.
  void toggle(
    Task task, {
    required List<String> orderedIds,
    required List<Task> allTasks,
    required bool isShiftPressed,
  }) {
    state = TaskSelectionUtils.handleSelection(
      task: task,
      lastSelectedTaskId: _anchorId,
      orderedIds: orderedIds,
      currentSelectedIds: state,
      allTasks: allTasks,
      isShiftPressed: isShiftPressed,
    );
    if (!isShiftPressed || _anchorId == null) _anchorId = task.id;
  }

  void clear() {
    _anchorId = null;
    state = const {};
  }
}

final NotifierProvider<HomeSelectionNotifier, Set<String>>
homeSelectionProvider =
    NotifierProvider.autoDispose<HomeSelectionNotifier, Set<String>>(
      HomeSelectionNotifier.new,
    );
