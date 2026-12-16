import 'package:carpe_diem/features/tasks/domain/task_date_shortcuts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('taskDateShortcuts', () {
    final thursday = DateTime(2026, 12, 31, 23);
    final friday = DateTime(2027);

    test(
      'unplanned tasks offer today and tomorrow across the year boundary',
      () {
        expect(taskDateShortcuts(today: thursday), {
          TaskDateShortcut.today: DateTime(2026, 12, 31),
          TaskDateShortcut.tomorrow: friday,
        });
      },
    );

    test('tasks planned today offer next week from Friday through Sunday', () {
      for (var day = 31; day <= 34; day++) {
        final today = DateTime(2026, 12, day, 12);
        expect(taskDateShortcuts(today: today, referenceDate: today), {
          TaskDateShortcut.tomorrow: DateTime(2026, 12, day + 1),
          if (day > 31) TaskDateShortcut.nextWeek: DateTime(2027, 1, 4),
        });
      }
    });

    test('next day follows the reference date across the month boundary', () {
      expect(
        taskDateShortcuts(today: friday, referenceDate: DateTime(2027, 1, 31)),
        {
          TaskDateShortcut.today: friday,
          TaskDateShortcut.nextDay: DateTime(2027, 2),
        },
      );
    });
  });
}
