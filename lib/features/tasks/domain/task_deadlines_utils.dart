import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/deadline_sort.dart';

/// Effective deadlines, soonest first, of the open unscheduled [tasks] that
/// fall between [start] and [end] (inclusive). Mirrors what the backlog
/// deadlines tab lists; subtasks inherit their ancestor's deadline.
List<DateTime> unscheduledDeadlinesInWindow(
  Iterable<Task> tasks,
  DateTime start,
  DateTime end,
) {
  final byId = {for (final t in tasks) t.id: t};
  final from = start.normalize;
  final to = end.normalize;
  final deadlines = <DateTime>[];
  for (final t in tasks) {
    if (t.scheduledDate != null || t.isCompleted) continue;
    final d = effectiveDeadline(t, (id) => byId[id])?.normalize;
    if (d != null && !d.isBefore(from) && !d.isAfter(to)) deadlines.add(d);
  }
  return deadlines..sort();
}
