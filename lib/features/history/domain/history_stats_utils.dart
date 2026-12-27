import 'dart:math';

import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/history/data/models/history_insights.dart';

const velocityBaselineDays = 56;
const velocityRecentDays = 7;
const velocityNewProjectDays = 14;
const int insightsWindowDays = velocityBaselineDays + velocityRecentDays;
const int insightsWeeks = insightsWindowDays ~/ DateTime.daysPerWeek;
const onTimeMinProjectTasks = 5;

/// Projects that completed fewer or more tasks than their own usual pace.
///
/// Usual pace is completions per day over the 56 days before the last 7. It
/// is always divided by the full 56 days, so a project with one old task has
/// a tiny pace and never ranks. The window is the last 7 days, or the time
/// since the last completion when that is longer; a gaining project always
/// has a 7 day window. Delta is actual minus expected completions in that
/// window (negative is behind), so volume ranks above percentage. Projects
/// whose first completion is under 14 days before the window are marked new,
/// since their usual pace is not established yet. Projects with no open tasks
/// or a delta under 1 either way are dropped. Sorted by size of the delta.
List<ProjectVelocity> projectVelocity(
  Iterable<Completion> completions,
  Map<String, int> openCounts, {
  required DateTime now,
}) {
  final recentStart = now.subtract(const Duration(days: velocityRecentDays));
  final baselineStart = recentStart.subtract(
    const Duration(days: velocityBaselineDays),
  );
  final newCutoff = recentStart.subtract(
    const Duration(days: velocityNewProjectDays),
  );

  final byProject = <String, List<DateTime>>{};
  for (final c in completions) {
    final id = c.projectId;
    if (id == null || (openCounts[id] ?? 0) == 0) continue;
    (byProject[id] ??= []).add(c.completedAt);
  }

  final result = <ProjectVelocity>[];
  byProject.forEach((id, dates) {
    final first = dates.reduce((a, b) => a.isBefore(b) ? a : b);
    final last = dates.reduce((a, b) => a.isAfter(b) ? a : b);
    final baseline = dates
        .where((d) => !d.isBefore(baselineStart) && d.isBefore(recentStart))
        .length;
    final recent = dates.where((d) => !d.isBefore(recentStart)).length;

    final perDay = baseline / velocityBaselineDays;
    final windowDays = max(
      velocityRecentDays.toDouble(),
      last.fractionalDaysUntil(now),
    );
    final delta = recent - perDay * windowDays;
    if (delta.abs() < 1) return;

    result.add(
      ProjectVelocity(
        projectId: id,
        usualPerWeek: perDay * 7,
        recentPerWeek: recent / windowDays * 7,
        delta: delta,
        isNew: first.isAfter(newCutoff),
        lastCompletedAt: last,
      ),
    );
  });

  result.sort((a, b) => b.delta.abs().compareTo(a.delta.abs()));
  return result;
}

/// Completions per calendar day, keyed by midnight.
Map<DateTime, int> dailyCounts(Iterable<DateTime> completions) {
  final counts = <DateTime, int>{};
  for (final d in completions) {
    counts.update(d.normalize, (v) => v + 1, ifAbsent: () => 1);
  }
  return counts;
}

/// Period shown by the activity heatmap: the last 12 months for a null
/// [year], otherwise that calendar year, ending today for the current year.
/// The start is clamped to [firstCompleted] so days before the first ever
/// completion never read as a vacation.
({DateTime start, DateTime end}) activityWindow(
  int? year, {
  required DateTime now,
  DateTime? firstCompleted,
}) {
  var start = year == null
      ? DateTime(now.year - 1, now.month, now.day + 1)
      : DateTime(year);
  final end = year == null || year == now.year
      ? now.normalize
      : DateTime(year, 12, 31);
  final first = firstCompleted?.normalize;
  if (first != null && first.isAfter(start)) start = first;
  return (start: start, end: end);
}

double? _median(List<double> values) {
  if (values.isEmpty) return null;
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}

/// How often tasks were done by the first day they were planned for.
///
/// Counts tasks whose first planned day is on or after [windowStart]. Open
/// tasks count as late once that day has passed, unless they went back to the
/// backlog. Automatically dated tasks were never planned and are skipped.
/// Projects need [onTimeMinProjectTasks] counted tasks to be ranked.
OnTimeStats onTimeStats(
  Iterable<PlannedTask> tasks, {
  required DateTime windowStart,
  required DateTime now,
  required Set<String> activeProjectIds,
}) {
  final ahead = <int>[];
  final sameDay = <int>[];
  final byProject = <String, List<int>>{};

  for (final t in tasks) {
    if (t.isAutoDated || t.plannedDay.isBeforeDay(windowStart)) continue;
    final isOpen = t.completedAt == null;
    if (isOpen && (!t.hasDate || !t.plannedDay.isBeforeDay(now))) continue;

    final daysLate = max(0, t.plannedDay.daysUntil(t.completedAt ?? now));
    (t.plannedAt.isBeforeDay(t.plannedDay) ? ahead : sameDay).add(daysLate);
    final id = t.projectId;
    if (id != null && activeProjectIds.contains(id)) {
      (byProject[id] ??= []).add(daysLate);
    }
  }

  final latest = [
    for (final MapEntry(key: id, value: days) in byProject.entries)
      if (days.length >= onTimeMinProjectTasks)
        (
          projectId: id,
          daysLate: days.reduce((a, b) => a + b) / days.length,
          late: days.where((d) => d > 0).length,
          total: days.length,
        ),
  ]..sort((a, b) => b.daysLate.compareTo(a.daysLate));

  return OnTimeStats(
    plannedAhead: _score(ahead),
    sameDay: _score(sameDay),
    // why: below 0.05 the average is shown as 0.0
    latestProjects: latest.where((p) => p.daysLate >= 0.05).take(3).toList(),
  );
}

OnTimeScore _score(List<int> daysLate) =>
    (onTime: daysLate.where((d) => d == 0).length, total: daysLate.length);

/// Count and median age of the open undated tasks created at [openCreatedAt].
BacklogStats backlogStats(
  Iterable<DateTime> openCreatedAt, {
  required DateTime now,
}) => BacklogStats(
  medianAgeDays: _median([
    for (final created in openCreatedAt) created.fractionalDaysUntil(now),
  ]),
  openCount: openCreatedAt.length,
);

/// Tasks created and finished per calendar week, oldest first, for the week
/// of [now] and the weeks before it. Weeks without tasks are zero.
List<WeekGrowth> weeklyGrowth(
  Iterable<DateTime> created,
  Iterable<DateTime> finished, {
  required DateTime now,
  required int firstDayOfWeek,
}) {
  Map<DateTime, int> perWeek(Iterable<DateTime> dates) =>
      dailyCounts(dates.map((d) => d.startOfWeek(firstDayOfWeek)));

  final createdPerWeek = perWeek(created);
  final finishedPerWeek = perWeek(finished);
  final current = now.startOfWeek(firstDayOfWeek);
  return [
    for (var ago = insightsWeeks - 1; ago >= 0; ago--)
      if (DateTime(
            current.year,
            current.month,
            current.day - ago * DateTime.daysPerWeek,
          )
          case final start)
        (
          start: start,
          created: createdPerWeek[start] ?? 0,
          finished: finishedPerWeek[start] ?? 0,
        ),
  ];
}

/// Tasks finished in the last 7 days against a usual week.
///
/// A usual week is averaged over the 56 days before that, or the days since
/// [firstCompleted] when that is shorter. It is null with less than a week of
/// history.
FinishedPace finishedPace(
  Iterable<DateTime> finished, {
  required DateTime now,
  required DateTime? firstCompleted,
}) {
  final recentStart = now.subtract(const Duration(days: velocityRecentDays));
  var start = recentStart.subtract(const Duration(days: velocityBaselineDays));
  if (firstCompleted != null && firstCompleted.isAfter(start)) {
    start = firstCompleted;
  }
  final days = start.fractionalDaysUntil(recentStart);
  final baseline = finished.where(
    (d) => !d.isBefore(start) && d.isBefore(recentStart),
  );
  return (
    recent: finished.where((d) => !d.isBefore(recentStart)).length,
    usual: firstCompleted == null || days < DateTime.daysPerWeek
        ? null
        : (baseline.length / days * DateTime.daysPerWeek).round(),
  );
}
