import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';

/// The task's own deadline, or else the nearest ancestor's deadline.
/// Ancestors [lookup] can't resolve end the walk.
DateTime? effectiveDeadline(Task task, Task? Function(String id) lookup) {
  final visited = <String>{};
  Task? current = task;
  while (current != null && visited.add(current.id)) {
    if (current.deadline != null) return current.deadline;
    final parentId = current.parentId;
    current = parentId == null ? null : lookup(parentId);
  }
  return null;
}

/// Ids of subtasks in [tasks] whose own deadline falls on a different day
/// than their parent's effective deadline; those leave the parent's group.
Set<String> detachedSubtaskIds(
  Iterable<Task> tasks,
  Task? Function(String id) lookup,
) => {
  for (final t in tasks)
    if (t.deadline != null && t.parentId != null)
      if (lookup(t.parentId!) case final parent?)
        if (effectiveDeadline(parent, lookup)?.normalize !=
            t.deadline!.normalize)
          t.id,
};

/// Returns [tasks] ordered nearest [deadlineOf] first; tasks without a
/// deadline go last and ties keep their incoming order.
List<Task> sortByDeadline(
  DateTime? Function(Task) deadlineOf,
  Iterable<Task> tasks,
) {
  final indexed = [for (final (i, t) in tasks.indexed) (i, t, deadlineOf(t))]
    ..sort((a, b) {
      final da = a.$3;
      final db = b.$3;
      if (da == null || db == null) {
        if (da != db) return da == null ? 1 : -1;
        return a.$1.compareTo(b.$1);
      }
      final byDeadline = da.compareTo(db);
      return byDeadline != 0 ? byDeadline : a.$1.compareTo(b.$1);
    });
  return [for (final (_, task, _) in indexed) task];
}
