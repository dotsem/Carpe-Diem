import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/features/common/presentation/shell/right_sidebar/right_sidebar_provider.dart';
import 'package:carpe_diem/features/common/presentation/shortcuts/shortcut_keys.dart';
import 'package:dotmaterial/dotmaterial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Delete, cancel and save row pinned to the bottom of the task form.
///
/// A non-null [onSubmitAndAddMore] joins a "create and add another" half to
/// the save button.
class TaskFormFooter extends ConsumerWidget {
  final bool isEditing;
  final VoidCallback onDelete;
  final VoidCallback onSubmit;
  final VoidCallback? onSubmitAndAddMore;

  const TaskFormFooter({
    required this.isEditing,
    required this.onDelete,
    required this.onSubmit,
    this.onSubmitAndAddMore,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        if (isEditing)
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Delete Task',
            style: IconButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: onDelete,
          ),
        const Spacer(),
        TextButton(
          onPressed: () => ref.read(rightSidebarProvider.notifier).pop(),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 8),
        if (onSubmitAndAddMore case final addMore?)
          _CreateAndAddMoreButton(onCreate: onSubmit, onAddMore: addMore)
        else
          FilledButton(
            onPressed: onSubmit,
            child: Text(isEditing ? 'Save Changes' : 'Create Task'),
          ),
      ],
    );
  }
}

class _CreateAndAddMoreButton extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onAddMore;

  const _CreateAndAddMoreButton({
    required this.onCreate,
    required this.onAddMore,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Tooltip(
          message: 'Create Task ($modKey+Enter)',
          child: SplitButtonHalf(
            side: SplitSide.leading,
            onPressed: onCreate,
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            child: const Text('Create Task'),
          ),
        ),
        Tooltip(
          message: 'Create & add another ($modKey+Shift+Enter)',
          child: SplitButtonHalf(
            side: SplitSide.trailing,
            onPressed: onAddMore,
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            child: const Icon(Icons.playlist_add, size: 18),
          ),
        ),
      ],
    );
  }
}
