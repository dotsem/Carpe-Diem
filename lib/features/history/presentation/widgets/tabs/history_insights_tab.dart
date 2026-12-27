import 'package:carpe_diem/core/theme/app_breakpoints.dart';
import 'package:carpe_diem/features/history/presentation/providers/history_insights_provider.dart';
import 'package:carpe_diem/features/history/presentation/widgets/on_time_card.dart';
import 'package:carpe_diem/features/history/presentation/widgets/progress_card.dart';
import 'package:carpe_diem/features/history/presentation/widgets/project_pace_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HistoryInsightsTab extends ConsumerWidget {
  static const _maxWidth = 1100.0;

  const HistoryInsightsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(historyInsightsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Text(
              'Could not load insights',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          data: (insights) {
            final onTime = OnTimeCard(insights: insights);
            final projects = ProjectPaceCard(velocity: insights.velocity);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  // why: on wide windows names and numbers drift too far apart
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProgressCard(
                          pace: insights.pace,
                          growth: insights.growth,
                          backlog: insights.backlog,
                        ),
                        if (constraints.isAtLeast(AppBreakpoint.md))
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: onTime),
                              const SizedBox(width: 24),
                              Expanded(child: projects),
                            ],
                          )
                        else ...[
                          onTime,
                          projects,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
  }
}
