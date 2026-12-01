import 'package:carpe_diem/features/tasks/data/models/task.dart';

/// Returns [tasks] ordered nearest deadline first; tasks without a deadline
/// go last and ties keep their incoming order.
List<Task> sortByDeadline(Iterable<Task> tasks) {
  final indexed = tasks.indexed.toList()
    ..sort((a, b) {
      final da = a.$2.deadline;
      final db = b.$2.deadline;
      if (da == null || db == null) {
        if (da != db) return da == null ? 1 : -1;
        return a.$1.compareTo(b.$1);
      }
      final byDeadline = da.compareTo(db);
      return byDeadline != 0 ? byDeadline : a.$1.compareTo(b.$1);
    });
  return [for (final (_, task) in indexed) task];
}
