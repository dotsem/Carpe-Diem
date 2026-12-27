typedef Completion = ({String? projectId, DateTime completedAt});

/// A task with the first day it was ever planned for.
///
/// `completedAt` is null while the task is open. `isAutoDated` marks a date
/// set by starting or completing an undated task instead of by planning.
typedef PlannedTask = ({
  String? projectId,
  DateTime createdAt,
  DateTime plannedAt,
  DateTime plannedDay,
  DateTime? completedAt,
  bool hasDate,
  bool isAutoDated,
});
typedef OnTimeScore = ({int onTime, int total});

class OnTimeStats {
  final OnTimeScore plannedAhead;
  final OnTimeScore sameDay;
  final List<({String projectId, double daysLate})> latestProjects;

  const OnTimeStats({
    required this.plannedAhead,
    required this.sameDay,
    required this.latestProjects,
  });
}

class BacklogStats {
  final double? medianWaitDays;
  final double? medianAgeDays;
  final int openCount;

  const BacklogStats({
    required this.openCount,
    this.medianWaitDays,
    this.medianAgeDays,
  });
}

class ProjectVelocity {
  final String projectId;
  final double usualPerWeek;
  final double recentPerWeek;
  final double delta;
  final bool isNew;
  final DateTime lastCompletedAt;

  const ProjectVelocity({
    required this.projectId,
    required this.usualPerWeek,
    required this.recentPerWeek,
    required this.delta,
    required this.isNew,
    required this.lastCompletedAt,
  });
}

class CompletionGap {
  final DateTime start;
  final DateTime end;
  final int days;

  const CompletionGap({
    required this.start,
    required this.end,
    required this.days,
  });
}

class HistoryInsights {
  final List<ProjectVelocity> velocity;
  final BacklogStats backlog;
  final DateTime windowStart;
  final DateTime? trackingSince;

  /// Null until the first task event is logged.
  final OnTimeStats? onTime;

  const HistoryInsights({
    required this.velocity,
    required this.backlog,
    required this.windowStart,
    this.trackingSince,
    this.onTime,
  });
}

class ActivityData {
  final Map<DateTime, int> dailyCounts;
  final DateTime start;
  final DateTime end;

  const ActivityData({
    required this.dailyCounts,
    required this.start,
    required this.end,
  });
}
