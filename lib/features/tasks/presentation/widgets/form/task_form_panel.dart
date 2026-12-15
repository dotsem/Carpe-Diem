import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/sticky_footer_layout.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tags/presentation/providers/tag_provider.dart';
import 'package:carpe_diem/features/tags/presentation/utils/tag_sync_utils.dart';
import 'package:carpe_diem/features/tags/presentation/widgets/tag_highlighting_controller.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_placement.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/coordinated_menu_controller.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/sections/task_form_footer.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_fields.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_shortcuts.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/task_form_values.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/utils/task_form_delete_handler.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/utils/task_form_details_loader.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/form/utils/task_form_submit_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TaskFormPanel extends ConsumerStatefulWidget {
  final Task? initialTask;
  final DateTime? initialDate;
  final String? initialProjectId;
  final String? initialParentId;
  final List<String>? initialLabelIds;

  const TaskFormPanel({
    super.key,
    this.initialTask,
    this.initialDate,
    this.initialProjectId,
    this.initialParentId,
    this.initialLabelIds,
  });

  @override
  ConsumerState<TaskFormPanel> createState() => _TaskFormPanelState();
}

class _TaskFormPanelState extends ConsumerState<TaskFormPanel> {
  late final TagHighlightingController _titleController;
  final _descController = TextEditingController();
  late TaskFormValues _v;
  String? _titleError;
  List<Task> _projectTasks = [];
  List<String> _inheritedLabelIds = [];
  List<String> _previousParsedIds = [];
  final _menus = TaskFormMenuControllers();
  final _titleFocus = FocusNode();

  bool get isEditing => widget.initialTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.initialTask;
    _titleController = TagHighlightingController(
      text: task?.title,
      getExistingTagNames: () =>
          ref.read(tagProvider).tags.map((t) => t.name).toList(),
    );

    if (task != null) {
      _descController.text = task.description ?? '';
      _v = TaskFormValues.fromTask(task);

      _previousParsedIds = TagSyncUtils.parsedTagIds(
        task.title,
        ref.read(tagProvider).tags,
      );
    } else {
      _v = TaskFormValues(
        scheduledDate: widget.initialDate,
        projectId: widget.initialProjectId,
        placement: TaskPlacement.bottom,
        parentId: widget.initialParentId,
        labelIds: List.of(widget.initialLabelIds ?? const []),
      );
    }

    _titleController.addListener(_onTitleChanged);
    _loadProjectDetails();
  }

  void _onTitleChanged() {
    if (_titleError != null && _titleController.text.trim().isNotEmpty) {
      setState(() => _titleError = null);
    }

    final newTagIds = TagSyncUtils.syncTitleToPicker(
      text: _titleController.text,
      allTags: ref.read(tagProvider).tags,
      currentSelectedIds: _v.tagIds,
      previousParsedIds: _previousParsedIds,
      mode: ref.read(settingsProvider).get(Settings.tagAbsorption),
    );

    _previousParsedIds = TagSyncUtils.parsedTagIds(
      _titleController.text,
      ref.read(tagProvider).tags,
    );

    final set1 = Set<String>.from(_v.tagIds);
    final set2 = Set<String>.from(newTagIds);
    if (set1.length != set2.length || !set1.containsAll(set2)) {
      setState(() => _v = _v.copyWith(tagIds: newTagIds));
    }
  }

  Future<void> _loadProjectDetails() async {
    final details = await TaskFormDetailsLoader.loadDetails(
      ref: ref,
      isEditing: isEditing,
      parentId: _v.parentId,
      currentProjectId: _v.projectId,
      currentScheduledDate: _v.scheduledDate,
      currentDeadline: _v.deadline,
    );

    if (!mounted || details == null) return;

    setState(() {
      _v = _v.copyWith(
        projectId: details.selectedProjectId,
        scheduledDate: details.scheduledDate,
        deadline: details.deadline,
        blockedById: details.selectedProjectId == null ? null : _v.blockedById,
      );
      _projectTasks = details.projectTasks;
      _inheritedLabelIds = details.inheritedLabelIds;
    });
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    _descController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StickyFooterLayout(
      footer: TaskFormFooter(
        isEditing: isEditing,
        onDelete: _onDelete,
        onSubmit: _submit,
        onSubmitAndAddMore: _onSubmitAndAddMore,
      ),
      child: TaskFormShortcuts(
        onPlacementChanged: (p) =>
            setState(() => _v = _v.copyWith(placement: p)),
        projectMenuController: _menus.project,
        scheduleController: _menus.schedule,
        deadlineController: _menus.deadline,
        blockerMenuController: _menus.blocker,
        labelMenuController: _menus.label,
        tagMenuController: _menus.tag,
        onAddSubtask: widget.initialTask != null ? _onAddSubtask : null,
        onSubmit: _submit,
        onSubmitAndAddMore: _onSubmitAndAddMore,
        child: TaskFormFields(
          values: _v,
          onChanged: (v) => setState(() => _v = v),
          onProjectChanged: (id) {
            setState(() => _v = _v.copyWith(projectId: id));
            _loadProjectDetails();
          },
          titleController: _titleController,
          descController: _descController,
          titleError: _titleError,
          menus: _menus,
          projectTasks: _projectTasks,
          inheritedLabelIds: _inheritedLabelIds,
          initialTask: widget.initialTask,
          titleFocusNode: _titleFocus,
        ),
      ),
    );
  }

  VoidCallback? get _onSubmitAndAddMore =>
      isEditing ? null : () => _submit(addMore: true);

  void _onAddSubtask() {
    if (widget.initialTask == null) return;
    context.openRightSidebar(
      AddTaskPanel(
        initialDate: _v.scheduledDate ?? widget.initialTask!.scheduledDate,
        initialProjectId: _v.projectId ?? widget.initialTask!.projectId,
        initialParentId: widget.initialTask!.id,
      ),
      ref,
    );
  }

  void _onDelete() {
    TaskFormDeleteHandler.confirmAndDelete(
      context: context,
      ref: ref,
      task: widget.initialTask,
    );
  }

  Future<void> _submit({bool addMore = false}) async {
    final rawTitle = _titleController.text.trim();
    if (rawTitle.isEmpty) {
      setState(() => _titleError = 'Task name is required');
      return;
    }

    final submitted = await TaskFormSubmitHandler.submit(
      context: context,
      ref: ref,
      rawTitle: rawTitle,
      description: _descController.text,
      values: _v,
      initialTask: widget.initialTask,
      keepOpen: addMore,
    );
    if (addMore && submitted && mounted) _resetForNext();
  }

  // why: clearing the title fires _onTitleChanged, so _v must be replaced
  // last or the listener would write stale tag ids back.
  void _resetForNext() {
    _previousParsedIds = [];
    _titleController.clear();
    _descController.clear();
    setState(() {
      _titleError = null;
      _v = _v.inheritable();
    });
    _titleFocus.requestFocus();
  }
}
