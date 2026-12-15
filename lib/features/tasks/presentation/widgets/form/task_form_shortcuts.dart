import 'package:carpe_diem/features/common/presentation/shortcuts/app_shortcuts.dart';
import 'package:carpe_diem/features/common/presentation/widgets/date_picker_button.dart';
import 'package:carpe_diem/features/tasks/data/models/task_placement.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TaskFormShortcuts extends StatelessWidget {
  final Widget child;
  final ValueChanged<TaskPlacement> onPlacementChanged;
  final MenuController projectMenuController;
  final DatePickerController scheduleController;
  final DatePickerController deadlineController;
  final MenuController? blockerMenuController;
  final MenuController? labelMenuController;
  final MenuController? tagMenuController;
  final VoidCallback? onAddSubtask;
  final VoidCallback onSubmit;
  final VoidCallback? onSubmitAndAddMore;

  const TaskFormShortcuts({
    required this.child,
    required this.onPlacementChanged,
    required this.projectMenuController,
    required this.scheduleController,
    required this.deadlineController,
    required this.onSubmit,
    super.key,
    this.blockerMenuController,
    this.labelMenuController,
    this.tagMenuController,
    this.onAddSubtask,
    this.onSubmitAndAddMore,
  });

  void _toggleMenu(MenuController? controller) {
    if (controller == null) return;
    if (controller.isOpen) {
      controller.close();
    } else {
      _closeOthers(controller);
      controller.open();
    }
  }

  void _closeOthers(MenuController current) {
    for (final c in [
      projectMenuController,
      blockerMenuController,
      labelMenuController,
      tagMenuController,
    ]) {
      if (c != null && !identical(c, current) && c.isOpen) {
        c.close();
      }
    }
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || !isControlOrMetaPressed()) return false;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        if (!HardwareKeyboard.instance.isShiftPressed) {
          onSubmit();
          return true;
        }
        final addMore = onSubmitAndAddMore;
        if (addMore == null) return false;
        addMore();
        return true;
      case LogicalKeyboardKey.digit1 || LogicalKeyboardKey.numpad1:
        onPlacementChanged(TaskPlacement.bottom);
        return true;
      case LogicalKeyboardKey.digit2 || LogicalKeyboardKey.numpad2:
        onPlacementChanged(TaskPlacement.middle);
        return true;
      case LogicalKeyboardKey.digit3 || LogicalKeyboardKey.numpad3:
        onPlacementChanged(TaskPlacement.top);
        return true;
      case LogicalKeyboardKey.digit4 || LogicalKeyboardKey.numpad4:
        onPlacementChanged(TaskPlacement.urgent);
        return true;
      case ProjectsKeys.keyboardKey:
        _toggleMenu(projectMenuController);
        return true;
      case BlockersKeys.keyboardKey:
        _toggleMenu(blockerMenuController);
        return true;
      case LabelsKeys.keyboardKey:
        _toggleMenu(labelMenuController);
        return true;
      case TagsKeys.keyboardKey:
        _toggleMenu(tagMenuController);
        return true;
      case ScheduleKeys.keyboardKey:
        scheduleController.open();
        return true;
      case DeadlineKeys.keyboardKey:
        deadlineController.open();
        return true;
      case SubtaskKeys.keyboardKey:
        if (onAddSubtask != null) {
          onAddSubtask!();
          return true;
        }
        return false;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShortcutRegistrar(
      shortcuts: taskDialogShortcutEntries,
      child: HardwareShortcuts(onKeyEvent: _handleKeyEvent, child: child),
    );
  }
}
