import 'package:carpe_diem/core/reorder/lexorank.dart';
import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/reorder/task_reorder_engine.dart';
import 'package:carpe_diem/features/tasks/domain/services/task_markdown_parser.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';

extension TaskBulkActions on TaskNotifier {
  Future<void> bulkUpdateTasks({
    required List<String> taskIds,
    bool? isUrgent,
    bool updateUrgent = false,
    DateTime? scheduledDate,
    bool updateScheduledDate = false,
    bool clearScheduledDate = false,
    String? projectId,
    bool updateProjectId = false,
    bool clearProjectId = false,
    DateTime? deadline,
    bool updateDeadline = false,
    bool clearDeadline = false,
    String? blockedById,
    bool updateBlockedById = false,
    bool clearBlockedById = false,
  }) async {
    await runCommand(() async {
      DateTime? projectDeadline;
      var shouldInheritDeadline = false;
      if (updateProjectId &&
          projectId != null &&
          settings.get(Settings.inheritProjectDeadline)) {
        final project = await projectRepo.getById(projectId);
        if (project?.deadline != null) {
          projectDeadline = project!.deadline;
          shouldInheritDeadline = true;
        }
      }

      final commands = <Command>[];
      for (final id in taskIds) {
        final task = await repo.getById(id);
        if (task != null) {
          final updated = task.copyWith(
            isUrgent: updateUrgent ? isUrgent ?? task.isUrgent : task.isUrgent,
            scheduledDate: clearScheduledDate
                ? null
                : (updateScheduledDate ? scheduledDate : task.scheduledDate),
            projectId: clearProjectId
                ? null
                : (updateProjectId ? projectId : task.projectId),
            deadline: clearDeadline
                ? null
                : (updateDeadline
                      ? deadline
                      : (shouldInheritDeadline
                            ? projectDeadline
                            : task.deadline)),
            blockedById: clearBlockedById
                ? null
                : (updateBlockedById ? blockedById : task.blockedById),
          );
          commands.add(
            UpdateCommand(
              repo: repo,
              previous: task,
              next: updated,
              displayName: task.title,
            ),
          );
          if (settings.get(Settings.inheritParentDeadline) &&
              updated.deadline != null) {
            final propCmds = await deadlinePropagationService
                .buildPropagationCommands(updated);
            commands.addAll(propCmds);
          }
        }
      }

      if (commands.isNotEmpty) {
        return CompoundCommand(commands, 'Update ${commands.length} tasks');
      }
      return null;
    });
  }

  Future<void> bulkDeleteTasks({required List<String> taskIds}) async {
    await runCommand(() async {
      final allIdsToDelete = <String>{...taskIds};
      for (final id in taskIds) {
        final subtasks = await subtaskService.getAllSubtasksFromRepo(id);
        for (final s in subtasks) {
          allIdsToDelete.add(s.id);
        }
      }

      final commands = <Command>[];
      for (final id in allIdsToDelete) {
        final task = await repo.getById(id);
        if (task != null) {
          commands.add(
            DeleteCommand(
              repo: repo,
              item: task,
              id: task.id,
              displayName: task.title,
            ),
          );
        }
      }

      if (commands.isNotEmpty) {
        return CompoundCommand(commands, 'Delete ${commands.length} tasks');
      }
      return null;
    });
  }

  Future<void> importTasksFromMarkdown({
    required String markdown,
    required String? projectId,
  }) async {
    final tasks = TaskMarkdownParser.parseMarkdown(markdown);
    if (tasks.isEmpty) return;

    await runCommand(() async {
      DateTime? projectDeadline;
      if (projectId != null && settings.get(Settings.inheritProjectDeadline)) {
        final project = await projectRepo.getById(projectId);
        projectDeadline = project?.deadline;
      }

      final existing = await reorderService.getRelevantTasksList(
        parentId: null,
        projectId: projectId,
        scheduledDate: null,
      );

      final dummy = Task(
        id: '',
        title: '',
        projectId: projectId,
        deadline: projectDeadline?.normalize,
        createdAt: DateTime.now(),
      );

      final activeList = existing
          .where(
            (t) => TaskReorderEngine.inSameGroup(t, dummy, settings.taskPrefs),
          )
          .toList();

      String? currentRank;
      for (var i = activeList.length - 1; i >= 0 && currentRank == null; i--) {
        currentRank = TaskReorderEngine.getEffectiveRank(activeList, i);
      }

      final commands = <Command>[];
      for (final task in tasks) {
        currentRank = currentRank == null
            ? LexoRank.defaultRank
            : LexoRank.generateBottom(currentRank);
        final resolved = task.copyWith(
          projectId: projectId,
          deadline: projectDeadline,
          sortOrder: currentRank,
        );
        commands.add(
          CreateCommand(
            repo: repo,
            item: resolved,
            id: resolved.id,
            displayName: resolved.title,
          ),
        );
      }

      return CompoundCommand(commands, 'Import ${tasks.length} tasks');
    });
  }
}
