import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/domain/history_stats_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 17, 12);

  List<Completion> spread(String id, int count, DateTime from, int days) => [
    for (var i = 0; i < count; i++)
      (
        projectId: id,
        completedAt: from.add(Duration(hours: i * 24 * days ~/ count)),
      ),
  ];

  group('projectVelocity', () {
    test('one task then weeks of nothing does not rank', () {
      final c = [
        (projectId: 'a', completedAt: now.subtract(const Duration(days: 21))),
      ];
      expect(projectVelocity(c, {'a': 2}, now: now), isEmpty);
    });

    test('a busy project that slowed down ranks by lost volume', () {
      final baseline = spread(
        'busy',
        168,
        now.subtract(const Duration(days: 63)),
        56,
      );
      final recent = spread(
        'busy',
        3,
        now.subtract(const Duration(days: 6)),
        6,
      );
      final result = projectVelocity(
        [...baseline, ...recent],
        {'busy': 5},
        now: now,
      );
      expect(result, hasLength(1));
      expect(result.first.delta, closeTo(-18, 0.5));
      expect(result.first.isIdle, isFalse);
      expect(result.first.usualPerWeek, closeTo(21, 0.5));
    });

    test('project with no open tasks is excluded', () {
      final baseline = spread(
        'done',
        168,
        now.subtract(const Duration(days: 63)),
        56,
      );
      expect(projectVelocity(baseline, {}, now: now), isEmpty);
    });

    test('longer idle stretch grows the window', () {
      final baseline = spread(
        'p',
        56,
        now.subtract(const Duration(days: 63)),
        40,
      );
      final result = projectVelocity(baseline, {'p': 1}, now: now);
      expect(result.single.recentPerWeek, 0);
      expect(result.single.isIdle, isTrue);
      expect(result.single.delta, lessThan(-5));
    });

    test('sorts by shortfall and skips tasks without a project', () {
      final big = spread(
        'big',
        168,
        now.subtract(const Duration(days: 63)),
        56,
      );
      final small = spread(
        'small',
        56,
        now.subtract(const Duration(days: 63)),
        56,
      );
      final none = [
        (projectId: null, completedAt: now.subtract(const Duration(days: 30))),
      ];
      final result = projectVelocity(
        [...small, ...big, ...none],
        {'big': 1, 'small': 1},
        now: now,
      );
      expect(result.map((v) => v.projectId), ['big', 'small']);
    });

    test('a project busier than usual ranks as gaining', () {
      final baseline = spread(
        'g',
        56,
        now.subtract(const Duration(days: 63)),
        56,
      );
      final recent = spread('g', 21, now.subtract(const Duration(days: 6)), 6);
      final result = projectVelocity(
        [...baseline, ...recent],
        {'g': 1},
        now: now,
      );
      expect(result.single.delta, closeTo(14, 0.5));
      expect(result.single.isNew, isFalse);
    });

    test('a recently started project is kept and marked new', () {
      final c = spread('n', 10, now.subtract(const Duration(days: 9)), 9);
      final result = projectVelocity(c, {'n': 1}, now: now);
      expect(result.single.delta, greaterThan(0));
      expect(result.single.isNew, isTrue);
    });
  });

  group('finishedPace', () {
    List<DateTime> daily(int fromDaysAgo, int toDaysAgo) => [
      for (var ago = fromDaysAgo; ago >= toDaysAgo; ago--)
        now.subtract(Duration(days: ago)),
    ];

    test('compares the last 7 days with a usual week before them', () {
      final pace = finishedPace(
        [...daily(63, 8), now.subtract(const Duration(days: 1))],
        now: now,
        firstCompleted: DateTime(2025),
      );
      expect(pace, (recent: 1, usual: 7));
    });

    test('quiet weeks after the first completion lower the usual week', () {
      final pace = finishedPace(
        daily(35, 8),
        now: now,
        firstCompleted: DateTime(2025),
      );
      expect(pace, (recent: 0, usual: 4));
    });

    test('a new user is averaged over the days since they started', () {
      final pace = finishedPace(
        daily(21, 8),
        now: now,
        firstCompleted: now.subtract(const Duration(days: 21)),
      );
      expect(pace.usual, 7);
    });

    test('has no usual week with less than a week of history', () {
      final first = now.subtract(const Duration(days: 13));
      expect(
        finishedPace([first], now: now, firstCompleted: first).usual,
        isNull,
      );
      expect(finishedPace([], now: now, firstCompleted: null).usual, isNull);
    });
  });

  test('dailyCounts groups by calendar day', () {
    final counts = dailyCounts([
      DateTime(2026, 11, 1, 8),
      DateTime(2026, 11, 1, 20),
      DateTime(2026, 11, 2, 8),
    ]);
    expect(counts[DateTime(2026, 11)], 2);
    expect(counts[DateTime(2026, 11, 2)], 1);
  });

  group('activityWindow', () {
    final today = DateTime(2026, 11, 17, 15);

    test('null year is the last 12 months ending today', () {
      final w = activityWindow(null, now: today);
      expect(w.start, DateTime(2025, 11, 18));
      expect(w.end, DateTime(2026, 11, 17));
    });

    test('past year is the whole calendar year', () {
      final w = activityWindow(2025, now: today);
      expect(w.start, DateTime(2025));
      expect(w.end, DateTime(2025, 12, 31));
    });

    test('current year ends today', () {
      final w = activityWindow(2026, now: today);
      expect(w.start, DateTime(2026));
      expect(w.end, DateTime(2026, 11, 17));
    });

    test('start is clamped to the first completion', () {
      final w = activityWindow(
        null,
        now: today,
        firstCompleted: DateTime(2026, 3, 9, 14),
      );
      expect(w.start, DateTime(2026, 3, 9));
    });

    test('year before the first completion gives an empty window', () {
      final w = activityWindow(
        2024,
        now: today,
        firstCompleted: DateTime(2026, 3, 9),
      );
      expect(w.start.isAfter(w.end), isTrue);
    });
  });
}
