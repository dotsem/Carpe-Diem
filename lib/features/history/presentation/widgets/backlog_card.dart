import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/presentation/widgets/overview_stat_card.dart';
import 'package:carpe_diem/features/history/presentation/widgets/section_header.dart';
import 'package:flutter/material.dart';

class BacklogCard extends StatelessWidget {
  final BacklogStats stats;

  const BacklogCard({required this.stats, super.key});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('BACKLOG'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: OverviewStatCard(
                label: 'Wait to schedule',
                value: _format(stats.medianWaitDays),
                icon: Icons.hourglass_empty,
                color: muted,
                caption: 'Median time before a task gets a date',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OverviewStatCard(
                label: 'Open task age',
                value: _format(stats.medianAgeDays),
                icon: Icons.inbox_outlined,
                color: muted,
                caption: 'Median of ${stats.openCount} tasks without a date',
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _format(double? days) => switch (days) {
    null => '–',
    < 1 => '<1d',
    _ => '${days.round()}d',
  };
}
