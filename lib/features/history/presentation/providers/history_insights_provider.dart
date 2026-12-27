import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/domain/history_stats_utils.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final FutureProvider<HistoryInsights>
historyInsightsProvider = FutureProvider.autoDispose<HistoryInsights>((
  ref,
) async {
  // why: survive tab switches; HistoryScreen invalidates on open and on filter or range change
  ref.keepAlive();
  final insightsRepo = ref.read(historyInsightsRepositoryProvider);
  final activeIds = ref
      .read(projectProvider)
      .projects
      .where((p) => p.isActive)
      .map((p) => p.id)
      .toSet();
  final now = DateTime.now();
  final windowStart = DateTime(
    now.year,
    now.month,
    now.day - insightsWindowDays,
  );

  final completions = await insightsRepo.getCompletionsSince(windowStart);
  final openCounts = await insightsRepo.getOpenCountsByProject();
  final trackingSince = await insightsRepo.getTrackingStart();
  final planned = await insightsRepo.getPlannedTasksSince(windowStart);

  return HistoryInsights(
    windowStart: windowStart,
    trackingSince: trackingSince,
    velocity: projectVelocity(
      completions.where((c) => activeIds.contains(c.projectId)),
      openCounts,
      now: now,
    ),
    onTime: trackingSince == null
        ? null
        : onTimeStats(
            planned,
            windowStart: windowStart,
            now: now,
            activeProjectIds: activeIds,
          ),
    backlog: backlogStats(
      planned,
      await insightsRepo.getOpenUndatedCreatedAt(),
      windowStart: windowStart,
      now: now,
    ),
  );
});
