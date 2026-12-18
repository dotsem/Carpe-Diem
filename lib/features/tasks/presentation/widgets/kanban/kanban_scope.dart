import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:flutter/widgets.dart';

/// Marks a subtree as part of the kanban board and carries its selection.
class KanbanScope extends InheritedWidget {
  /// Selected tasks visible on the board, in board order.
  final List<Task> selection;
  final ValueChanged<Task>? onSelectedChanged;

  /// Drops the whole [selection] in the column for [TaskStatus], around the
  /// rank the dragged task would get (null: keep its current rank).
  final void Function(Task dragged, TaskStatus status, String? anchor)?
  onBlockDrop;

  const KanbanScope({
    required super.child,
    super.key,
    this.selection = const [],
    this.onSelectedChanged,
    this.onBlockDrop,
  });

  static bool of(BuildContext context) => maybeOf(context) != null;

  static KanbanScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KanbanScope>();

  /// For callbacks, where depending on the scope is not allowed.
  static KanbanScope? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<KanbanScope>();

  bool get isSelecting => selection.isNotEmpty;

  bool isSelected(String taskId) => selection.any((t) => t.id == taskId);

  /// Whether dragging [task] moves the whole selection.
  bool movesBlock(Task task) =>
      onBlockDrop != null && selection.length > 1 && isSelected(task.id);

  @override
  bool updateShouldNotify(KanbanScope oldWidget) =>
      selection != oldWidget.selection;
}
