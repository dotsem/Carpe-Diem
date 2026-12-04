import 'package:carpe_diem/core/constants/app_motion.dart';
import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/core/utils/color_utils.dart';
import 'package:carpe_diem/features/common/presentation/widgets/chip/label_chip.dart';
import 'package:carpe_diem/features/labels/data/models/label.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/projects/data/models/project.dart';
import 'package:carpe_diem/features/projects/presentation/widgets/context_menu/project_card_context_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProjectCard extends ConsumerStatefulWidget {
  final Project project;
  final VoidCallback? onTap;
  final FocusNode? focusNode;
  final bool isHighlighted;

  const ProjectCard({
    required this.project,
    super.key,
    this.onTap,
    this.focusNode,
    this.isHighlighted = false,
  });

  @override
  ConsumerState<ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends ConsumerState<ProjectCard> {
  bool _isFocused = false;

  @override
  void didUpdateWidget(covariant ProjectCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode == null && oldWidget.focusNode != null) {
      _isFocused = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.focusNode ?? ChangeNotifier(),
      builder: (context, _) {
        final hasFocus =
            (widget.focusNode != null
                ? widget.focusNode!.hasFocus
                : _isFocused) ||
            widget.isHighlighted;
        return Opacity(
          opacity: widget.project.isActive ? 1.0 : 0.6,
          child: SizedBox(
            width: 240,
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: hasFocus
                    ? const BorderSide(color: AppColors.accent, width: 2)
                    : BorderSide(
                        color: widget.project.isActive
                            ? (widget.project.isUrgent
                                  ? AppColors.error
                                  : Colors.transparent)
                            : Theme.of(context).colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.3),
                      ),
              ),
              child: InkWell(
                focusNode: widget.focusNode,
                onTap: widget.onTap,
                mouseCursor: SystemMouseCursors.click,
                onFocusChange: (focused) {
                  if (focused && mounted) {
                    Scrollable.ensureVisible(
                      context,
                      duration: AppDurations.fast,
                      curve: AppCurves.standard,
                      alignment: 0.5,
                    );
                  }
                  if (widget.focusNode == null) {
                    setState(() => _isFocused = focused);
                  }
                },
                onSecondaryTapDown: (details) => showProjectCardContextMenu(
                  context,
                  details.globalPosition,
                  ref,
                  widget.project,
                ),
                onLongPress: () {
                  final box = context.findRenderObject()! as RenderBox;
                  final pos = box.localToGlobal(box.size.center(Offset.zero));
                  showProjectCardContextMenu(context, pos, ref, widget.project);
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: widget.project.color.themeDependentColor(
                                context,
                              ),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.project.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (widget.project.isUrgent)
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHigh,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: AppColors.error,
                                semanticLabel: 'Urgent',
                              ),
                            ),
                        ],
                      ),
                      if (widget.project.description != null &&
                          widget.project.description!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.project.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (widget.project.deadline != null) ...[
                        const SizedBox(height: 8),
                        _DeadlineRow(deadline: widget.project.deadline!),
                      ],
                      const SizedBox(height: 12),
                      () {
                        final labelState = ref.watch(labelProvider);
                        final labels = widget.project.labelIds
                            .map(labelState.getById)
                            .whereType<Label>()
                            .toList();
                        if (labels.isEmpty) return const SizedBox.shrink();

                        return Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: labels.map((label) {
                            return LabelChip(label: label);
                          }).toList(),
                        );
                      }(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// TODO add color when dealine approaches
class _DeadlineRow extends StatelessWidget {
  final DateTime deadline;
  const _DeadlineRow({required this.deadline});

  @override
  Widget build(BuildContext context) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return Row(
      children: [
        Icon(
          Icons.timer_outlined,
          size: 14,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Text(
          'Deadline: ${months[deadline.month - 1]} ${deadline.day}',
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
