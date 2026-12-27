import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/domain/history_stats_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 17, 12);
  final windowStart = DateTime(2026, 9, 15);

  PlannedTask task({
    required DateTime plannedAt,
    required DateTime plannedDay,
    DateTime? completedAt,
    DateTime? createdAt,
    String? projectId,
    bool hasDate = true,
    bool isAutoDated = false,
  }) => (
    projectId: projectId,
    createdAt: createdAt ?? plannedAt,
    plannedAt: plannedAt,
    plannedDay: plannedDay,
    completedAt: completedAt,
    hasDate: hasDate,
    isAutoDated: isAutoDated,
  );

  /// Planned on Nov 9 for Nov 10.
  PlannedTask ahead({
    DateTime? completedAt,
    String? projectId,
    bool hasDate = true,
  }) => task(
    plannedAt: DateTime(2026, 11, 9, 20),
    plannedDay: DateTime(2026, 11, 10),
    completedAt: completedAt,
    projectId: projectId,
    hasDate: hasDate,
  );

  OnTimeStats onTime(List<PlannedTask> tasks, {Set<String> active = const {}}) {
    return onTimeStats(
      tasks,
      windowStart: windowStart,
      now: now,
      activeProjectIds: active,
    );
  }

  group('onTimeStats', () {
    test('done on or before the planned day is on time, later is late', () {
      final stats = onTime([
        ahead(completedAt: DateTime(2026, 11, 9, 22)),
        ahead(completedAt: DateTime(2026, 11, 10, 23, 59)),
        ahead(completedAt: DateTime(2026, 11, 11, 0, 1)),
      ]);
      expect(stats.plannedAhead, (onTime: 2, total: 3));
      expect(stats.sameDay, (onTime: 0, total: 0));
    });

    test('an open task is late once its planned day has passed', () {
      expect(onTime([ahead()]).plannedAhead, (onTime: 0, total: 1));
    });

    test('an open task sent back to the backlog is not counted', () {
      expect(onTime([ahead(hasDate: false)]).plannedAhead, (
        onTime: 0,
        total: 0,
      ));
    });

    test('a task due today only counts once it is done', () {
      PlannedTask today({DateTime? completedAt}) => task(
        plannedAt: DateTime(2026, 11, 16),
        plannedDay: DateTime(2026, 11, 17),
        completedAt: completedAt,
      );
      expect(
        onTime([
          today(),
          today(completedAt: DateTime(2026, 11, 17, 9)),
        ]).plannedAhead,
        (onTime: 1, total: 1),
      );
    });

    test('tasks added on the planned day are scored separately', () {
      final stats = onTime([
        ahead(),
        task(
          plannedAt: DateTime(2026, 11, 10, 0, 1),
          plannedDay: DateTime(2026, 11, 10),
          completedAt: DateTime(2026, 11, 10, 17),
        ),
      ]);
      expect(stats.plannedAhead, (onTime: 0, total: 1));
      expect(stats.sameDay, (onTime: 1, total: 1));
    });

    test('automatically dated tasks are not counted', () {
      final stats = onTime([
        task(
          plannedAt: DateTime(2026, 11, 10, 9),
          plannedDay: DateTime(2026, 11, 10),
          completedAt: DateTime(2026, 11, 10, 9),
          isAutoDated: true,
        ),
      ]);
      expect(stats.sameDay.total, 0);
    });

    test('the window includes its first day and nothing before it', () {
      PlannedTask on(DateTime day) =>
          task(plannedAt: DateTime(2026, 9), plannedDay: day, completedAt: day);
      expect(
        onTime([on(windowStart), on(DateTime(2026, 9, 14))]).plannedAhead.total,
        1,
      );
    });

    group('latest projects', () {
      List<PlannedTask> late(String id, int days, {int count = 5}) => [
        for (var i = 0; i < count; i++)
          ahead(projectId: id, completedAt: DateTime(2026, 11, 10 + days)),
      ];

      test('ranks by average days late and keeps the worst three', () {
        final stats = onTime(
          [...late('a', 1), ...late('b', 4), ...late('c', 2), ...late('d', 3)],
          active: {'a', 'b', 'c', 'd'},
        );
        expect(stats.latestProjects, [
          (projectId: 'b', daysLate: 4.0),
          (projectId: 'd', daysLate: 3.0),
          (projectId: 'c', daysLate: 2.0),
        ]);
      });

      test('an early task counts as 0 days, not as negative', () {
        final stats = onTime(
          [
            ...late('a', 5, count: 4),
            ahead(projectId: 'a', completedAt: DateTime(2026, 11, 5)),
          ],
          active: {'a'},
        );
        expect(stats.latestProjects.single.daysLate, 4);
      });

      test('an open overdue task counts the days so far', () {
        final stats = onTime(
          List.filled(5, ahead(projectId: 'a')),
          active: {'a'},
        );
        expect(stats.latestProjects.single.daysLate, 7);
      });

      test('leaves out small, inactive and on-time projects', () {
        final stats = onTime(
          [
            ...late('small', 3, count: 4),
            ...late('inactive', 3),
            ...late('punctual', 0),
            ...late('almost', 0, count: 29),
            ...late('almost', 1, count: 1),
          ],
          active: {'small', 'punctual', 'almost'},
        );
        expect(stats.latestProjects, isEmpty);
      });

      test('days late are calendar days across a dst change', () {
        final stats = onTime(
          List.filled(
            5,
            task(
              projectId: 'a',
              plannedAt: DateTime(2026, 10, 23),
              plannedDay: DateTime(2026, 10, 24),
              completedAt: DateTime(2026, 10, 26, 0, 5),
            ),
          ),
          active: {'a'},
        );
        expect(stats.latestProjects.single.daysLate, 2);
      });
    });
  });

  group('backlogStats', () {
    BacklogStats backlog(
      List<PlannedTask> tasks, [
      List<DateTime> open = const [],
    ]) => backlogStats(tasks, open, windowStart: windowStart, now: now);

    PlannedTask waited(int days, {bool isAutoDated = false}) => task(
      createdAt: DateTime(2026, 11, 10 - days),
      plannedAt: DateTime(2026, 11, 10),
      plannedDay: DateTime(2026, 11, 10),
      isAutoDated: isAutoDated,
    );

    test('median wait covers tasks that waited, however they were dated', () {
      expect(
        backlog([waited(2), waited(4, isAutoDated: true)]).medianWaitDays,
        3,
      );
    });

    test('tasks dated within a minute of creation never waited', () {
      final created = DateTime(2026, 11, 10, 9);
      final stats = backlog([
        task(
          createdAt: created,
          plannedAt: created.add(const Duration(seconds: 59)),
          plannedDay: DateTime(2026, 11, 10),
        ),
        waited(6),
      ]);
      expect(stats.medianWaitDays, 6);
    });

    test('tasks scheduled before the window are left out', () {
      final stats = backlog([
        task(
          createdAt: DateTime(2026, 9),
          plannedAt: DateTime(2026, 9, 14),
          plannedDay: DateTime(2026, 11, 10),
        ),
      ]);
      expect(stats.medianWaitDays, isNull);
    });

    test('reports count and median age of open tasks', () {
      final stats = backlog([], [
        DateTime(2026, 11, 16, 12),
        DateTime(2026, 11, 7, 12),
        DateTime(2025, 11, 17, 12),
      ]);
      expect(stats.openCount, 3);
      expect(stats.medianAgeDays, 10);
    });

    test('an empty backlog has no age', () {
      expect(backlog([]).openCount, 0);
      expect(backlog([]).medianAgeDays, isNull);
    });
  });
}
