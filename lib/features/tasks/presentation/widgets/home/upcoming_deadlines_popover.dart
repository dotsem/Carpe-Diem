import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_completion_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_deadline_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hover card listing the tasks behind the upcoming deadlines tile; its height
/// follows the number of tasks up to [maxHeight], then it scrolls.
class UpcomingDeadlinesPopover extends ConsumerWidget {
  static const double width = 360;
  static const double maxHeight = 420;

  /// Hides the popover, called after a task is opened for editing.
  final VoidCallback onClose;

  const UpcomingDeadlinesPopover({required this.onClose, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(upcomingDeadlineTasksProvider).value ?? const [];
    if (tasks.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;

    return Material(
      elevation: 8,
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: width,
          maxHeight: maxHeight,
        ),
        child: ListView.builder(
          shrinkWrap: true,
          padding: const EdgeInsets.all(8),
          itemCount: tasks.length,
          itemBuilder: (context, i) =>
              _DeadlineTaskCard(task: tasks[i].$1, onClose: onClose),
        ),
      ),
    );
  }
}

class _DeadlineTaskCard extends ConsumerWidget {
  final Task task;
  final VoidCallback onClose;

  const _DeadlineTaskCard({required this.task, required this.onClose});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectId = task.projectId;
    final project = projectId == null
        ? null
        : ref.watch(projectProvider).getById(projectId);

    return TaskCard(
      task: task,
      project: project,
      onToggle: (_) => ref.read(taskProvider.notifier).toggleComplete(task),
      onTap: () {
        context.openRightSidebar(EditTaskPanel(task.id), ref);
        onClose();
      },
    );
  }
}
