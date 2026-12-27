typedef Completion = ({String? projectId, DateTime completedAt});
typedef Creation = ({String? projectId, DateTime createdAt});

/// Tasks created and finished in the week that begins on `start`.
typedef WeekGrowth = ({DateTime start, int created, int finished});

/// A task with the first day it was ever planned for.
///
/// `completedAt` is null while the task is open. `isAutoDated` marks a date
/// set by starting or completing an undated task instead of by planning.
typedef PlannedTask = ({
  String? projectId,
  DateTime plannedAt,
  DateTime plannedDay,
  DateTime? completedAt,
  bool hasDate,
  bool isAutoDated,
});
typedef OnTimeScore = ({int onTime, int total});
typedef LateProject = ({
  String projectId,
  double daysLate,
  int late,
  int total,
});

/// Tasks finished in the last 7 days, and in a usual week if that is known.
typedef FinishedPace = ({int recent, int? usual});

class OnTimeStats {
  final OnTimeScore plannedAhead;
  final OnTimeScore sameDay;
  final List<LateProject> latestProjects;

  const OnTimeStats({
    required this.plannedAhead,
    required this.sameDay,
    required this.latestProjects,
  });
}

class BacklogStats {
  final double? medianAgeDays;
  final int openCount;

  const BacklogStats({required this.openCount, this.medianAgeDays});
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

  /// Nothing was completed in the recent window.
  bool get isIdle => recentPerWeek == 0;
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
  final FinishedPace pace;
  final BacklogStats backlog;
  final List<WeekGrowth> growth;
  final DateTime windowStart;
  final DateTime? trackingSince;

  /// Null until the first task event is logged.
  final OnTimeStats? onTime;

  const HistoryInsights({
    required this.velocity,
    required this.pace,
    required this.backlog,
    required this.growth,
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
