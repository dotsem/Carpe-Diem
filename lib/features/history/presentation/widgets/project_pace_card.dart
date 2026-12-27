import 'package:carpe_diem/core/theme/app_theme.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/presentation/widgets/project_insight_row.dart';
import 'package:carpe_diem/features/history/presentation/widgets/section_header.dart';
import 'package:flutter/material.dart';

/// Projects that differ from their usual pace, grouped by what is going on.
class ProjectPaceCard extends StatelessWidget {
  final List<ProjectVelocity> velocity;

  const ProjectPaceCard({required this.velocity, super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ahead = velocity.where((v) => v.delta > 0).toList();
    final slowing = velocity.where((v) => v.delta < 0 && !v.isIdle).toList();
    // why: an idle project's delta grows every day, so rank by its usual pace
    final idle = velocity.where((v) => v.isIdle).toList()
      ..sort((a, b) => b.usualPerWeek.compareTo(a.usualPerWeek));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('PROJECTS', trailing: 'Last 7 days'),
        if (velocity.isEmpty)
          Text(
            'No project is ahead of or behind its usual pace.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (ahead.isNotEmpty)
                    _ProjectGroup(
                      label: 'Ahead',
                      rows: [
                        for (final v in ahead)
                          _paceRow(
                            v,
                            'ahead',
                            isDark
                                ? AppColors.success
                                : AppColors.successOnLight,
                          ),
                      ],
                    ),
                  if (slowing.isNotEmpty)
                    _ProjectGroup(
                      label: 'Slowing down',
                      rows: [
                        for (final v in slowing)
                          _paceRow(
                            v,
                            'behind',
                            isDark ? Colors.orange : AppColors.behindOnLight,
                          ),
                      ],
                    ),
                  if (idle.isNotEmpty)
                    _ProjectGroup(
                      label: 'Idle',
                      rows: [
                        for (final v in idle)
                          ProjectInsightRow(
                            projectId: v.projectId,
                            subtitle: 'usually ${_perWeek(v.usualPerWeek)}/wk',
                            trailing:
                                '${v.lastCompletedAt.daysUntil(DateTime.now())} days',
                            isNew: v.isNew,
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _paceRow(ProjectVelocity v, String direction, Color color) =>
      ProjectInsightRow(
        projectId: v.projectId,
        subtitle:
            'usually ${_perWeek(v.usualPerWeek)}/wk, '
            'now ${_perWeek(v.recentPerWeek)}/wk',
        trailing: '~${v.delta.abs().round()} $direction',
        trailingColor: color,
        isNew: v.isNew,
      );

  String _perWeek(double v) =>
      v >= 10 ? v.round().toString() : v.toStringAsFixed(1);
}

class _ProjectGroup extends StatefulWidget {
  final String label;
  final List<Widget> rows;

  const _ProjectGroup({required this.label, required this.rows});

  @override
  State<_ProjectGroup> createState() => _ProjectGroupState();
}

class _ProjectGroupState extends State<_ProjectGroup> {
  static const _collapsedCount = 3;

  bool _showsAll = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProjectGroupLabel(widget.label),
        ...rows.take(_showsAll ? rows.length : _collapsedCount),
        if (rows.length > _collapsedCount)
          TextButton(
            onPressed: () => setState(() => _showsAll = !_showsAll),
            child: Text(_showsAll ? 'Show less' : 'Show all ${rows.length}'),
          ),
      ],
    );
  }
}
