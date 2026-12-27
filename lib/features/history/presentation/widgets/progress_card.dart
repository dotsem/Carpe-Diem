import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/presentation/widgets/backlog_growth_chart.dart';
import 'package:carpe_diem/features/history/presentation/widgets/section_header.dart';
import 'package:flutter/material.dart';

class ProgressCard extends StatelessWidget {
  final FinishedPace pace;
  final List<WeekGrowth> growth;
  final BacklogStats backlog;

  const ProgressCard({
    required this.pace,
    required this.growth,
    required this.backlog,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('PROGRESS'),
        BacklogGrowthChart(weeks: growth, pace: pace),
        const SizedBox(height: 12),
        Text(
          switch (backlog.medianAgeDays) {
            null => 'No open tasks without a date.',
            final age =>
              'Open tasks without a date: ${backlog.openCount}, '
                  'median age ${age < 1 ? 'under a day' : '${age.round()} days'}.',
          },
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
