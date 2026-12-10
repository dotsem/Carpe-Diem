import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/deadline_sort.dart';

/// The open unscheduled [tasks] whose effective deadline falls between
/// [start] and [end] (inclusive), paired with that deadline, soonest first;
/// ties keep their incoming order. Mirrors what the backlog deadlines tab
/// lists; subtasks inherit their ancestor's deadline.
List<(Task, DateTime)> unscheduledDeadlineTasksInWindow(
  Iterable<Task> tasks,
  DateTime start,
  DateTime end,
) {
  final byId = {for (final t in tasks) t.id: t};
  final from = start.normalize;
  final to = end.normalize;
  final deadlines = <String, DateTime>{};
  for (final t in tasks) {
    if (t.scheduledDate != null || t.isCompleted) continue;
    final d = effectiveDeadline(t, (id) => byId[id])?.normalize;
    if (d != null && !d.isBefore(from) && !d.isAfter(to)) deadlines[t.id] = d;
  }
  final matched = tasks.where((t) => deadlines.containsKey(t.id));
  return [
    for (final t in sortByDeadline((t) => deadlines[t.id], matched))
      (t, deadlines[t.id]!),
  ];
}
