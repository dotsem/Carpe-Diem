import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/domain/history_stats_utils.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/settings/domain/settings.dart';
import 'package:carpe_diem/features/settings/presentation/providers/settings_provider.dart';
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
  bool isIncluded(String? projectId) =>
      projectId == null || activeIds.contains(projectId);
  final now = DateTime.now();
  final windowStart = DateTime(
    now.year,
    now.month,
    now.day - insightsWindowDays,
  );

  final completions = await insightsRepo.getCompletionsSince(windowStart);
  final creations = await insightsRepo.getCreationsSince(windowStart);
  final finished = completions
      .where((c) => isIncluded(c.projectId))
      .map((c) => c.completedAt)
      .toList();
  final firstCompleted = await ref
      .read(historyRepositoryProvider)
      .getFirstCompletedDate();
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
    pace: finishedPace(finished, now: now, firstCompleted: firstCompleted),
    backlog: backlogStats(
      await insightsRepo.getOpenUndatedCreatedAt(),
      now: now,
    ),
    growth: weeklyGrowth(
      creations.where((c) => isIncluded(c.projectId)).map((c) => c.createdAt),
      finished,
      now: now,
      firstDayOfWeek: ref.read(settingsProvider).get(Settings.firstDayOfWeek),
    ),
  );
});
