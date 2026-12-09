import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_placement.dart';
import 'package:carpe_diem/features/tasks/domain/task_draft.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'task_form_values.freezed.dart';

/// The fields a user has entered in the task form, without title and
/// description (their controllers own that text).
///
/// A null [placement] means "unchanged" when editing.
@freezed
abstract class TaskFormValues with _$TaskFormValues {
  const TaskFormValues._();
  const factory TaskFormValues({
    DateTime? scheduledDate,
    DateTime? deadline,
    String? projectId,
    String? blockedById,
    String? parentId,
    @Default([]) List<String> labelIds,
    @Default([]) List<String> tagIds,
    TaskPlacement? placement,
  }) = _TaskFormValues;

  factory TaskFormValues.fromTask(Task task) => TaskFormValues(
    scheduledDate: task.scheduledDate,
    deadline: task.deadline,
    projectId: task.projectId,
    blockedById: task.blockedById,
    parentId: task.parentId,
    labelIds: List.of(task.labelIds),
    tagIds: List.of(task.tagIds),
    placement: task.isUrgent ? TaskPlacement.urgent : null,
  );

  TaskDraft toDraft(String title, String? description) => TaskDraft(
    title: title,
    description: description,
    scheduledDate: scheduledDate,
    projectId: projectId,
    deadline: deadline,
    blockedById: blockedById,
    parentId: parentId,
    placement: placement ?? TaskPlacement.bottom,
    labelIds: labelIds,
    tagIds: tagIds,
  );

  /// The fields that group tasks together; everything describing a single
  /// task resets to the defaults of a new form.
  TaskFormValues inheritable() => TaskFormValues(
    scheduledDate: scheduledDate,
    projectId: projectId,
    parentId: parentId,
    labelIds: labelIds,
    placement: TaskPlacement.bottom,
  );
}
