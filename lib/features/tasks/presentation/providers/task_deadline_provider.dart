import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tasks/domain/task_deadlines_utils.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final upcomingDeadlinesProvider = FutureProvider<List<DateTime>>((ref) async {
  ref.watch(taskProvider.select((s) => s.allTasks));
  final days = ref.watch(daysRangeProvider);
  final all = await ref.watch(taskRepositoryProvider).getAll();
  return unscheduledDeadlinesInWindow(all, days.first, days.last);
});
