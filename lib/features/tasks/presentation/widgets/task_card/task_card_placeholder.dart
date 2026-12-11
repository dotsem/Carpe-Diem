import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/base_task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskCardPlaceholder extends ConsumerWidget {
  final Task task;
  final double opacity;

  const TaskCardPlaceholder({
    required this.task,
    super.key,
    this.opacity = 0.5,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final project = task.projectId != null
        ? ref.watch(projectProvider).getById(task.projectId!)
        : null;

    return Opacity(
      opacity: opacity,
      child: IgnorePointer(
        child: BaseTaskCard(
          task: task,
          project: project,
          compactMode: settings.get(Settings.compactMode),
          showDescriptionOnCard: settings.get(Settings.showDescriptionOnCard),
          showHashtagInTitle: settings.get(Settings.showHashtagInTitle),
          taskGradientWidth: settings.get(Settings.taskGradientWidth),
          isOverdue: task.isOverdue,
        ),
      ),
    );
  }
}
