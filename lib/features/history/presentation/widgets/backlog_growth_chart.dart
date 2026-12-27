import 'dart:math';

import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BacklogGrowthChart extends StatelessWidget {
  final List<WeekGrowth> weeks;
  final FinishedPace pace;

  const BacklogGrowthChart({
    required this.weeks,
    required this.pace,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 12);
    final created = weeks.fold(0, (sum, w) => sum + w.created);
    final finished = weeks.fold(0, (sum, w) => sum + w.finished);
    final highest = weeks.fold(0, (m, w) => max(m, max(w.created, w.finished)));

    if (highest == 0) {
      return Text(
        'No tasks created or finished in the last ${weeks.length} weeks.',
        style: TextStyle(color: scheme.onSurfaceVariant),
      );
    }

    final createdColor = scheme.onSurfaceVariant.withValues(alpha: 0.5);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              switch (pace.usual) {
                null || 0 => '${pace.recent} finished in the last 7 days',
                final usual =>
                  '${pace.recent} finished in the last 7 days, '
                      'usually about $usual',
              },
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(switch (created - finished) {
              0 => 'As many created as finished in ${weeks.length} weeks',
              final net && > 0 =>
                '$net more created than finished in ${weeks.length} weeks',
              final net =>
                '${-net} more finished than created in ${weeks.length} weeks',
            }, style: TextStyle(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                _LegendItem(label: 'Created', color: createdColor),
                _LegendItem(label: 'Finished', color: scheme.primary),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, week) in weeks.indexed)
                  Expanded(
                    child: _WeekBars(
                      week: week,
                      isCurrent: i == weeks.length - 1,
                      highest: highest,
                      createdColor: createdColor,
                      finishedColor: scheme.primary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Numbers show created minus finished. '
              'Deleted tasks are not included.',
              style: muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendItem({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _WeekBars extends StatelessWidget {
  static const _height = 120.0;

  final WeekGrowth week;
  final bool isCurrent;
  final int highest;
  final Color createdColor;
  final Color finishedColor;

  const _WeekBars({
    required this.week,
    required this.isCurrent,
    required this.highest,
    required this.createdColor,
    required this.finishedColor,
  });

  @override
  Widget build(BuildContext context) {
    final name = isCurrent
        ? 'This week'
        : 'Week of ${DateFormat('MMM d').format(week.start)}';
    final details = '$name: ${week.created} created, ${week.finished} finished';

    final net = week.created - week.finished;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return Semantics(
      container: true,
      label: details,
      excludeSemantics: true,
      child: Tooltip(
        message: details,
        child: Column(
          children: [
            Text(
              switch (net) {
                > 0 => '+$net',
                < 0 => '−${-net}',
                _ => '0',
              },
              softWrap: false,
              style: TextStyle(color: muted, fontSize: 11),
            ),
            const SizedBox(height: 4),
            // why: the current week is unfinished, so its bars are faded
            Opacity(
              opacity: isCurrent ? 0.5 : 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _bar(week.created, createdColor),
                    const SizedBox(width: 2),
                    _bar(week.finished, finishedColor),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              // why: two short lines still fit nine columns on a phone
              isCurrent
                  ? 'This\nweek'
                  : DateFormat("MMM'\n'd").format(week.start),
              textAlign: TextAlign.center,
              softWrap: false,
              style: TextStyle(color: muted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(int count, Color color) => Flexible(
    child: Container(
      width: 20,
      height: _height * count / highest,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      ),
    ),
  );
}
