import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/domain/task_deadlines_utils.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/task_test_helpers.dart';

void main() {
  group('unscheduledDeadlineTasksInWindow deadlines', () {
    final start = DateTime(2026, 6, 10);
    final end = DateTime(2026, 6, 17);

    List<DateTime> run(List<Task> tasks) => [
      for (final (_, d) in unscheduledDeadlineTasksInWindow(tasks, start, end))
        d,
    ];

    test('keeps inclusive window edges and sorts soonest first', () {
      final result = run([
        createTestTask(id: 'a', deadline: DateTime(2026, 6, 17, 15)),
        createTestTask(id: 'b', deadline: DateTime(2026, 6, 10)),
      ]);

      expect(result, [DateTime(2026, 6, 10), DateTime(2026, 6, 17)]);
    });

    test('drops deadlines outside the window', () {
      expect(
        run([
          createTestTask(id: 'a', deadline: DateTime(2026, 6, 9)),
          createTestTask(id: 'b', deadline: DateTime(2026, 6, 18)),
        ]),
        isEmpty,
      );
    });

    test('drops scheduled and completed tasks', () {
      expect(
        run([
          createTestTask(
            id: 'a',
            deadline: DateTime(2026, 6, 12),
            scheduledDate: DateTime(2026, 6, 11),
          ),
          createTestTask(
            id: 'b',
            deadline: DateTime(2026, 6, 12),
            status: TaskStatus.done,
          ),
        ]),
        isEmpty,
      );
    });

    test('subtask inherits the ancestor deadline', () {
      final result = run([
        createTestTask(id: 'p', deadline: DateTime(2026, 6, 12)),
        createTestTask(id: 'c', parentId: 'p'),
      ]);

      expect(result, [DateTime(2026, 6, 12), DateTime(2026, 6, 12)]);
    });

    test('a task without any deadline is ignored', () {
      expect(run([createTestTask(id: 'a')]), isEmpty);
    });
  });

  group('unscheduledDeadlineTasksInWindow tasks', () {
    final start = DateTime(2026, 6, 10);
    final end = DateTime(2026, 6, 17);

    List<String> ids(List<Task> tasks) => unscheduledDeadlineTasksInWindow(
      tasks,
      start,
      end,
    ).map((e) => e.$1.id).toList();

    test('returns tasks ordered by effective deadline, ties keep order', () {
      expect(
        ids([
          createTestTask(id: 'late', deadline: DateTime(2026, 6, 15)),
          createTestTask(id: 'tie1', deadline: DateTime(2026, 6, 12, 9)),
          createTestTask(id: 'tie2', deadline: DateTime(2026, 6, 12, 18)),
        ]),
        ['tie1', 'tie2', 'late'],
      );
    });

    test('subtask is listed under its ancestor deadline', () {
      expect(
        ids([
          createTestTask(id: 'p', deadline: DateTime(2026, 6, 15)),
          createTestTask(id: 'other', deadline: DateTime(2026, 6, 12)),
          createTestTask(id: 'c', parentId: 'p'),
        ]),
        ['other', 'p', 'c'],
      );
    });

    test('drops scheduled, completed and out-of-window tasks', () {
      expect(
        ids([
          createTestTask(
            id: 'a',
            deadline: DateTime(2026, 6, 12),
            scheduledDate: DateTime(2026, 6, 11),
          ),
          createTestTask(
            id: 'b',
            deadline: DateTime(2026, 6, 12),
            status: TaskStatus.done,
          ),
          createTestTask(id: 'c', deadline: DateTime(2026, 6, 18)),
          createTestTask(id: 'd'),
        ]),
        isEmpty,
      );
    });
  });
}
