import 'package:carpe_diem/core/constants/app_motion.dart';
import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_state.dart';
import 'package:carpe_diem/features/common/presentation/widgets/chip/chip.dart';
import 'package:carpe_diem/features/common/presentation/widgets/chip/label_chip.dart';
import 'package:carpe_diem/features/common/presentation/widgets/chip/small_chip.dart';
import 'package:carpe_diem/features/common/presentation/widgets/chip/tag_chip.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/projects/data/models/project.dart';
import 'package:carpe_diem/features/tags/presentation/providers/tag_provider.dart';
import 'package:carpe_diem/features/tags/presentation/utils/tag_parser.dart';
import 'package:carpe_diem/features/tasks/data/models/task_hierarchy_node.dart';
import 'package:carpe_diem/features/tasks/domain/task_chip_resolution.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/subtask_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_card/parent_task_hover_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ParentGroupHeader extends ConsumerStatefulWidget {
  final ParentContainerNode node;
  final Project? project;
  final FocusNode? focusNode;
  final bool? isChecked;
  final bool selectionMode;
  final ValueChanged<bool?>? onToggle;
  final VoidCallback? onTap;
  final void Function(Offset localPosition, RenderBox renderBox)? onContextMenu;
  final Widget? trailing;
  final Widget Function(BuildContext context, bool isHovered)? trailingBuilder;
  final bool isHighlighted;

  const ParentGroupHeader({
    required this.node,
    super.key,
    this.project,
    this.focusNode,
    this.isChecked = false,
    this.selectionMode = false,
    this.onToggle,
    this.onTap,
    this.onContextMenu,
    this.trailing,
    this.trailingBuilder,
    this.isHighlighted = false,
  });

  @override
  ConsumerState<ParentGroupHeader> createState() => _ParentGroupHeaderState();
}

class _ParentGroupHeaderState extends ConsumerState<ParentGroupHeader> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final task = widget.node.task;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUrgent = widget.node.hasUrgentChild || task.isUrgent;
    final hasHighlight =
        (widget.focusNode?.hasFocus ?? false) || widget.isHighlighted;
    final isHoveredOrFocused = _isHovered || hasHighlight;

    final progressText =
        '${widget.node.completedSubtasks}/${widget.node.totalSubtasks}';
    final cleanTitle = TagParser.hideHashtagSymbols(task.title);

    ref.watch(labelProvider);
    ref.watch(tagProvider);

    final labelNotifier = ref.read(labelProvider.notifier);
    final tagNotifier = ref.read(tagProvider.notifier);

    final chips = resolveTaskChips(
      task: task,
      project: widget.project,
      labelLookup: labelNotifier.getById,
      tagLookup: tagNotifier.getById,
    );
    final labels = chips.labels;
    final tags = chips.tags;

    final customTrailing =
        widget.trailingBuilder?.call(context, isHoveredOrFocused) ??
        widget.trailing;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        focusNode: widget.focusNode,
        borderRadius: BorderRadius.circular(10),
        onHover: (hovered) => setState(() => _isHovered = hovered),
        onTap:
            widget.onTap ??
            () {
              ref
                  .read(collapsedSubtasksProvider.notifier)
                  .toggleCollapse(task.id);
            },
        onSecondaryTapDown: widget.onContextMenu != null
            ? (details) => widget.onContextMenu!(
                details.localPosition,
                context.findRenderObject()! as RenderBox,
              )
            : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: hasHighlight
                  ? colorScheme.primary
                  : (isUrgent
                        ? AppColors.error.withValues(alpha: 0.4)
                        : colorScheme.outlineVariant.withValues(alpha: 0.5)),
              width: hasHighlight ? 2 : (isUrgent ? 1.5 : 1),
            ),
          ),
          child: Row(
            children: [
              if (widget.selectionMode)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Checkbox(
                    value: widget.isChecked,
                    tristate: true,
                    onChanged: widget.onToggle,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                tooltip: widget.node.isCollapsed
                    ? 'Expand subtasks'
                    : 'Collapse subtasks',
                icon: Icon(
                  widget.node.isCollapsed
                      ? Icons.keyboard_arrow_right_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                onPressed: () {
                  ref
                      .read(collapsedSubtasksProvider.notifier)
                      .toggleCollapse(task.id);
                },
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        cleanTitle,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (widget.project != null ||
                        labels.isNotEmpty ||
                        tags.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      if (widget.project != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: ProjectChip(project: widget.project),
                        ),
                      ...labels.map(
                        (l) => Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: LabelChip(label: l, verticalPadding: 1),
                        ),
                      ),
                      ...tags.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: TagChip(tag: t, verticalPadding: 1),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isUrgent) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Urgent task or subtask',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.priority_high_rounded,
                          size: 12,
                          color: AppColors.error,
                        ),
                        SizedBox(width: 2),
                        Text(
                          'Urgent',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (task.deadline case final deadline?) ...[
                const SizedBox(width: 6),
                DeadlineChip(
                  deadline: deadline,
                  today: DateTime.now().normalize,
                  isCompleted: task.isCompleted,
                ),
              ],
              if (widget.node.plannedSubtasks > 0) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: '${widget.node.plannedSubtasks} planned subtasks',
                  child: SmallChip(
                    color: colorScheme.secondaryContainer.withValues(
                      alpha: 0.6,
                    ),
                    borderRadius: 6,
                    child: Text(
                      '${widget.node.plannedSubtasks} planned',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Tooltip(
                message: '$progressText subtasks completed',
                child: SmallChip(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: 6,
                  child: Text(
                    progressText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              ClipRect(
                child: AnimatedSize(
                  duration: AppDurations.layout,
                  curve: AppCurves.standard,
                  child: isHoveredOrFocused
                      ? Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child:
                              customTrailing ??
                              ParentTaskHoverActions(
                                task: task,
                                onEdit: () => context.openRightSidebar(
                                  EditTaskPanel(task.id),
                                  ref,
                                ),
                              ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
