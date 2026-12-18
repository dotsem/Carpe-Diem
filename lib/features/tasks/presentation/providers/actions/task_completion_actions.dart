import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/tasks/data/models/subtask_completion_conflict.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/domain/services/task_completion_service.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';

extension TaskCompletionActions on TaskNotifier {
  Future<void> updateTaskStatus(
    Task task,
    TaskStatus status, {
    String? newSortOrder,
    String? newPlanSortOrder,
  }) async {
    await runCommand(() async {
      final oldTask = await repo.getById(task.id) ?? task;
      return TaskCompletionService.buildStatusUpdateCommand(
        repo: repo,
        task: oldTask,
        status: status,
        newSortOrder: newSortOrder,
        newPlanSortOrder: newPlanSortOrder,
      );
    });
    if (status.isDone) await _promptParent(task);
  }

  /// Moves every task in [sortOrders] to [status] with its new rank, as one
  /// undoable command.
  Future<void> bulkMoveTasks(
    Map<String, String> sortOrders,
    TaskStatus status, {
    bool isPlanOrder = false,
  }) async {
    final moved = <Task>[];
    await runCommand(() async {
      final commands = <Command>[];
      for (final MapEntry(key: id, value: rank) in sortOrders.entries) {
        final task = await repo.getById(id);
        if (task == null) continue;
        moved.add(task);
        commands.add(
          TaskCompletionService.buildStatusUpdateCommand(
            repo: repo,
            task: task,
            status: status,
            newSortOrder: rank,
            newPlanSortOrder: isPlanOrder ? rank : null,
          ),
        );
      }
      return commands.isEmpty
          ? null
          : CompoundCommand(commands, 'Move ${commands.length} tasks');
    });
    if (!status.isDone) return;
    // shortcut: the prompt holds one parent, so with several parents only the last is asked
    final byParent = {for (final t in moved) ?t.parentId: t};
    for (final task in byParent.values) {
      await _promptParent(task);
    }
  }

  Future<void> startTask(Task task) => executeCommand(
    TaskCompletionService.buildStartCommand(repo: repo, task: task),
  );

  Future<SubtaskCompletionConflict?> checkSubtaskConflict(Task task) =>
      subtaskService.checkSubtaskConflict(task);

  Future<void> completeTask(Task task) async {
    await executeCommand(
      TaskCompletionService.buildCompleteCommand(repo: repo, task: task),
    );
    await _promptParent(task);
  }

  Future<void> _promptParent(Task task) =>
      parentCompletionPrompt.checkAfterCompleting(task);

  Future<SubtaskCompletionConflict?> toggleComplete(
    Task task, {
    bool useTimer = false,
  }) async {
    final timerNotifier = taskTimer;
    if (timerNotifier.isTaskPending(task.id)) {
      timerNotifier.cancelPending(task.id);
      return null;
    }

    Future<SubtaskCompletionConflict?> completeTaskWithPossibleTimer(
      Task task,
    ) async {
      final conflict = await checkSubtaskConflict(task);
      if (conflict != null) return conflict;
      if (useTimer) {
        timerNotifier.startPending(
          task.id,
          settings.get(Settings.taskCompletionDelay),
          () => completeTask(task),
        );
      } else {
        await completeTask(task);
      }
      return null;
    }

    switch (task.status) {
      case TaskStatus.todo:
        await startTask(task);
        return null;
      case TaskStatus.inProgress when settings.get(Settings.reviewState):
        await updateTaskStatus(task, TaskStatus.review);
        return null;
      case TaskStatus.inProgress:
      case TaskStatus.review:
        return await completeTaskWithPossibleTimer(task);
      case TaskStatus.done:
        await updateTaskStatus(task, TaskStatus.todo);
        return null;
    }
  }

  Future<void> completeParentWithCascade(SubtaskCompletionConflict conflict) =>
      executeCommand(
        TaskCompletionService.buildCompleteParentCascadeCommand(
          repo: repo,
          conflict: conflict,
        ),
      );

  Future<void> completeParentOnly(Task parentTask) => completeTask(parentTask);
}
