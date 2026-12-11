import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/presentation/widgets/hover_popover.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
import 'package:carpe_diem/features/tasks/domain/deadline_urgency.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/clock_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_deadline_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/home/home_tile.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/home/upcoming_deadlines_popover.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class UpcomingDeadlines extends ConsumerWidget {
  const UpcomingDeadlines({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deadlines = ref.watch(upcomingDeadlinesDateTimeProvider).value;
    if (deadlines == null || deadlines.isEmpty) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final today = ref.watch(clockProvider).normalize;
    final urgency = DeadlineUrgency.of(deadlines.first, today);
    final color = switch (urgency) {
      DeadlineUrgency.overdue || DeadlineUrgency.imminent => AppColors.error,
      DeadlineUrgency.approaching => AppColors.warning,
      DeadlineUrgency.none => scheme.onSurfaceVariant,
    };
    final count = deadlines.length;
    final showPopover = ref.watch(
      settingsProvider.select(
        (s) => s.get(Settings.showPopoverUpcomingDeadlines),
      ),
    );

    final tile = Semantics(
      label: '$count upcoming deadline${count == 1 ? '' : 's'}',
      child: HomeTile(
        color: scheme.surface,
        onTap: () => context.go('/tasks?tab=deadlines'),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.flag_outlined, size: 16, color: color),
            const SizedBox(height: 2),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
    if (!showPopover) return tile;
    return HoverPopover(
      popover: (_, close) => UpcomingDeadlinesPopover(onClose: close),
      child: tile,
    );
  }
}
