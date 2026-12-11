import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';

extension TaskScheduleActions on TaskNotifier {
  Future<void> rescheduleOverdue(Task task, DateTime newDate) async {
    final cmd = schedulingService.buildScheduleCascadeCommand(
      task: task,
      date: newDate,
      cascadeChildren: false,
      subtasks: const [],
    );
    await executeCommand(cmd);
  }

  Future<void> unScheduleTask(
    Task task, {
    bool resetStatus = false,
    bool unscheduleChildren = false,
  }) async {
    await runCommand(() async {
      final subtasks = unscheduleChildren
          ? await subtaskService.getAllSubtasksFromRepo(task.id)
          : <Task>[];
      return schedulingService.buildUnscheduleCascadeCommand(
        task: task,
        resetStatus: resetStatus,
        unscheduleChildren: unscheduleChildren,
        subtasks: subtasks,
      );
    }, autoSchedule: false);
  }

  Future<void> scheduleTaskWithCascade(
    Task task,
    DateTime date, {
    required bool cascadeChildren,
  }) async {
    await runCommand(() async {
      final subtasks = cascadeChildren
          ? await subtaskService.getAllSubtasksFromRepo(task.id)
          : <Task>[];
      return schedulingService.buildScheduleCascadeCommand(
        task: task,
        date: date,
        cascadeChildren: cascadeChildren,
        subtasks: subtasks,
      );
    });
  }

  Future<void> scheduleTasksForDate(List<String> taskIds, DateTime date) async {
    await runCommand(
      () => schedulingService.buildBulkScheduleCommand(
        taskIds: taskIds,
        date: date,
        getTaskById: repo.getById,
      ),
    );
  }

  Future<void> scheduleTasksForToday(List<String> taskIds) async {
    await scheduleTasksForDate(taskIds, DateTime.now());
  }

  Future<void> scheduleTasksForTomorrow(List<String> taskIds) async {
    await scheduleTasksForDate(
      taskIds,
      DateTime.now().add(const Duration(days: 1)),
    );
  }

  Future<void> scheduleTasksForNextDay(
    List<String> taskIds,
    DateTime selectedDate,
  ) async {
    final nextDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day + 1,
    );
    final normalized = nextDay.normalize;
    await scheduleTasksForDate(taskIds, normalized);
  }

  Future<void> scheduleTasksForNextWorkDay(List<String> taskIds) async {
    await scheduleTasksForDate(
      taskIds,
      DateTime.now().next(settings.get(Settings.firstDayOfWeek)),
    );
  }

  Future<Task?> pickAndScheduleRandomTask(List<Task> availableTasks) async {
    final task = schedulingService.pickRandomTask(availableTasks);
    if (task != null) await scheduleTasksForToday([task.id]);
    return task;
  }
}
