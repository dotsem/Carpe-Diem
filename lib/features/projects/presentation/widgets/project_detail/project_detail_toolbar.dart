import 'package:carpe_diem/features/filter/presentation/providers/filter_provider.dart';
import 'package:carpe_diem/features/filter/presentation/widgets/filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Filter bar under the project detail header.
class ProjectDetailToolbar extends ConsumerWidget {
  final int hiddenCount;
  final VoidCallback onShowFilter;

  const ProjectDetailToolbar({
    required this.hiddenCount,
    required this.onShowFilter,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final divider = Divider(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      height: 1,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        divider,
        FilterBar(
          filter: ref.watch(filterProvider).filter,
          isBypassed: ref.watch(filterProvider).isBypassed,
          ignoreProjects: true,
          hiddenCount: hiddenCount,
          hiddenItemType: 'tasks',
          onFilterTap: onShowFilter,
          onClearFilter: () => ref.read(filterProvider.notifier).clearFilter(),
        ),
        divider,
      ],
    );
  }
}
