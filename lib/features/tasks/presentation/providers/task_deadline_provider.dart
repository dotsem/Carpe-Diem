import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/task_deadlines_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Open unscheduled tasks with their effective deadline in the planning
/// window, soonest first.
final upcomingDeadlineTasksProvider = FutureProvider<List<(Task, DateTime)>>((
  ref,
) async {
  ref.watch(taskProvider.select((s) => s.allTasks));
  final days = ref.watch(daysRangeProvider);
  final all = await ref.watch(taskRepositoryProvider).getAll();
  return unscheduledDeadlineTasksInWindow(all, days.first, days.last);
});

final upcomingDeadlinesDateTimeProvider = FutureProvider<List<DateTime>>(
  (ref) async => [
    for (final (_, deadline) in await ref.watch(
      upcomingDeadlineTasksProvider.future,
    ))
      deadline,
  ],
);
