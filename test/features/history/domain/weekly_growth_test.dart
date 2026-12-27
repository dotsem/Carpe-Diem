import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/history/domain/history_stats_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('weeklyGrowth', () {
    // a Wednesday
    final now = DateTime(2026, 11, 18, 12);

    List<WeekGrowth> run({
      List<DateTime> created = const [],
      List<DateTime> finished = const [],
      int firstDayOfWeek = DateTime.monday,
      DateTime? at,
    }) => weeklyGrowth(
      created,
      finished,
      now: at ?? now,
      firstDayOfWeek: firstDayOfWeek,
    );

    test('always returns nine weeks, oldest first, zero when empty', () {
      final weeks = run();
      expect(weeks, hasLength(9));
      expect(weeks.first.start, DateTime(2026, 9, 21));
      expect(weeks.last.start, DateTime(2026, 11, 16));
      expect(weeks.every((w) => w.created == 0 && w.finished == 0), isTrue);
    });

    test('puts the first and last moment of a week in that week', () {
      final weeks = run(
        created: [
          DateTime(2026, 11, 9),
          DateTime(2026, 11, 15, 23, 59, 59),
          DateTime(2026, 11, 16),
        ],
        finished: [DateTime(2026, 11, 15, 23, 59, 59)],
      );
      expect(weeks[7], (start: DateTime(2026, 11, 9), created: 2, finished: 1));
      expect(weeks[8], (
        start: DateTime(2026, 11, 16),
        created: 1,
        finished: 0,
      ));
    });

    test('follows a sunday week start', () {
      final weeks = run(
        created: [DateTime(2026, 11, 15), DateTime(2026, 11, 14, 23)],
        firstDayOfWeek: DateTime.sunday,
      );
      expect(weeks[8].start, DateTime(2026, 11, 15));
      expect(weeks[8].created, 1);
      expect(weeks[7].created, 1);
    });

    test('ignores tasks before the first week', () {
      final weeks = run(created: [DateTime(2026, 9, 20, 23, 59)]);
      expect(weeks.every((w) => w.created == 0), isTrue);
    });

    test('keeps midnight tasks in the right week after a dst change', () {
      // clocks go forward on Sunday 29 March 2026 in Europe
      final weeks = run(
        at: DateTime(2026, 4, 8),
        firstDayOfWeek: DateTime.sunday,
        created: [
          DateTime(2026, 3, 28, 23, 30),
          DateTime(2026, 3, 29),
          DateTime(2026, 4),
        ],
      );
      expect(weeks[7], (start: DateTime(2026, 3, 29), created: 2, finished: 0));
      expect(weeks[6].created, 1);
    });
  });
}
