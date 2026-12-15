import 'package:carpe_diem/features/common/presentation/widgets/entity_timestamps_info.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tags/data/models/tag.dart';
import 'package:carpe_diem/features/tags/presentation/widgets/tag_highlighting_controller.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/coordinated_menu_controller.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/sections/categorization_section.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/sections/placement_section.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/sections/projects_and_blockers_section.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/sections/scheduling_section.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/sections/subtasks_list_section.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/sections/task_basics_section.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_values.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskFormFields extends ConsumerWidget {
  final TaskFormValues values;
  final ValueChanged<TaskFormValues> onChanged;
  final ValueChanged<String?> onProjectChanged;
  final TagHighlightingController titleController;
  final TextEditingController descController;
  final String? titleError;
  final TaskFormMenuControllers menus;
  final List<Task> projectTasks;
  final List<String> inheritedLabelIds;
  final Task? initialTask;
  final FocusNode? titleFocusNode;

  const TaskFormFields({
    required this.values,
    required this.onChanged,
    required this.onProjectChanged,
    required this.titleController,
    required this.descController,
    required this.titleError,
    required this.menus,
    required this.projectTasks,
    required this.inheritedLabelIds,
    required this.initialTask,
    this.titleFocusNode,
    super.key,
  });

  bool get _isEditing => initialTask != null;

  void _addTagFromMenu(WidgetRef ref, Tag tag) {
    if (ref.read(settingsProvider).get(Settings.keepTagsInTitle) ||
        values.tagIds.contains(tag.id)) {
      return;
    }
    onChanged(values.copyWith(tagIds: [...values.tagIds, tag.id]));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref
        .watch(projectProvider)
        .projects
        .where((p) => p.isActive)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TaskBasicsSection(
          parentId: values.parentId,
          onClearParent: () => onChanged(values.copyWith(parentId: null)),
          titleController: titleController,
          descController: descController,
          titleError: titleError,
          titleFocusNode: titleFocusNode,
          onTagSelected: (tag) => _addTagFromMenu(ref, tag),
        ),
        const SizedBox(height: 8),
        PlacementSection(
          placement: values.placement,
          onChanged: (p) => onChanged(values.copyWith(placement: p)),
        ),
        ProjectsAndBlockersSection(
          projects: projects,
          availableTasks: projectTasks,
          currentTaskId: initialTask?.id,
          selectedBlockerId: values.blockedById,
          selectedProjectId: values.projectId,
          projectMenuController: menus.project,
          blockerMenuController: menus.blocker,
          onChangedProject: onProjectChanged,
          onChangedBlockers: (id) =>
              onChanged(values.copyWith(blockedById: id)),
        ),
        SchedulingSection(
          scheduledDate: values.scheduledDate,
          onScheduledChanged: (d) =>
              onChanged(values.copyWith(scheduledDate: d)),
          deadline: values.deadline,
          onDeadlineChanged: (d) => onChanged(values.copyWith(deadline: d)),
          scheduleController: menus.schedule,
          deadlineController: menus.deadline,
          maxPlanningDays: ref
              .read(settingsProvider)
              .get(Settings.maxPlanningDays),
        ),
        CategorizationSection(
          selectedLabelIds: values.labelIds,
          inheritedLabelIds: inheritedLabelIds,
          onLabelsSelected: (ids) => onChanged(values.copyWith(labelIds: ids)),
          selectedTagIds: values.tagIds,
          onTagsSelected: (ids) => onChanged(values.copyWith(tagIds: ids)),
          labelMenuController: menus.label,
          tagMenuController: menus.tag,
        ),
        if (_isEditing && values.parentId == null) ...[
          const SizedBox(height: 16),
          SubtasksListSection(parentTask: initialTask!),
        ],
        if (_isEditing)
          EntityTimestampsInfo(
            createdAt: initialTask!.createdAt,
            updatedAt: initialTask!.updatedAt,
          ),
      ],
    );
  }
}
