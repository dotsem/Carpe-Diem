import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/domain/history_stats_utils.dart';
import 'package:carpe_diem/features/history/presentation/widgets/overview_stat_card.dart';
import 'package:carpe_diem/features/history/presentation/widgets/project_breakdown_item.dart';
import 'package:carpe_diem/features/history/presentation/widgets/section_header.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class OnTimeCard extends ConsumerWidget {
  final HistoryInsights insights;

  const OnTimeCard({required this.insights, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectProvider);
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final since = insights.trackingSince;
    final stats = insights.onTime;

    if (since == null || stats == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader('ON TIME'),
          Text(
            'Collecting data. Scheduling stats appear after a few days of use.',
            style: TextStyle(color: muted),
          ),
        ],
      );
    }

    final period = since.isAfter(insights.windowStart)
        ? 'Since ${DateFormat('MMM d').format(since)}'
        : 'Last ${insightsWindowDays ~/ DateTime.daysPerWeek} weeks';
    final OnTimeStats(:plannedAhead, :sameDay, latestProjects: latest) = stats;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('ON TIME', trailing: period),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _scoreCard(
                'Planned ahead',
                plannedAhead,
                Icons.event_available,
                scheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _scoreCard(
                'Added same day',
                sameDay,
                Icons.today,
                scheme.primary,
              ),
            ),
          ],
        ),
        if (latest.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'Average days late',
            style: TextStyle(color: muted, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          for (final p in latest)
            ProjectBreakdownItem(
              projectName: projects.getById(p.projectId)?.name ?? 'Project',
              valueLabel: '${p.daysLate.toStringAsFixed(1)} days',
              projectColor: projects.getById(p.projectId)?.color ?? muted,
              widthFactor: p.daysLate / latest.first.daysLate,
            ),
        ],
      ],
    );
  }

  Widget _scoreCard(
    String label,
    OnTimeScore score,
    IconData icon,
    Color color,
  ) {
    final (:onTime, :total) = score;
    return OverviewStatCard(
      label: label,
      value: total == 0 ? '–' : '${(onTime * 100 / total).round()}%',
      icon: icon,
      color: color,
      progress: total == 0 ? 0 : onTime / total,
      caption: total == 0 ? 'No tasks yet' : '$onTime of $total on time',
    );
  }
}
