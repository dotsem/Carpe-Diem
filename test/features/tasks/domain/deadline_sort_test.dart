import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/deadline_sort.dart';
import 'package:flutter_test/flutter_test.dart';

Task _task(String id, [DateTime? deadline, String? parentId]) => Task(
  id: id,
  title: id,
  createdAt: DateTime(2026),
  deadline: deadline,
  parentId: parentId,
);

extension on Map<String, Task> {
  Task? get(String id) => this[id];
}

void main() {
  group('deadline_sort', () {
    test('orders nearest first, keeps ties stable, puts no deadline last', () {
      final sorted = sortByDeadline((t) => t.deadline, [
        _task('none'),
        _task('late', DateTime(2026, 12, 20)),
        _task('tie1', DateTime(2026, 12, 3)),
        _task('overdue', DateTime(2026, 11, 28)),
        _task('tie2', DateTime(2026, 12, 3)),
      ]);

      expect(sorted.map((t) => t.id), [
        'overdue',
        'tie1',
        'tie2',
        'late',
        'none',
      ]);
    });

    test('effectiveDeadline falls back to the nearest ancestor deadline', () {
      final root = _task('root', DateTime(2026, 12, 9));
      final mid = _task('mid', null, 'root');
      final leaf = _task('leaf', null, 'mid');
      final own = _task('own', DateTime(2026, 12, 2), 'root');
      final byId = {
        for (final t in [root, mid, leaf, own]) t.id: t,
      };

      expect(effectiveDeadline(leaf, byId.get), DateTime(2026, 12, 9));
      expect(effectiveDeadline(own, byId.get), DateTime(2026, 12, 2));
      expect(effectiveDeadline(_task('orphan', null, 'gone'), byId.get), null);
    });

    test('effectiveDeadline stops on a parent cycle', () {
      final a = _task('a', null, 'b');
      final b = _task('b', null, 'a');
      final byId = {a.id: a, b.id: b};

      expect(effectiveDeadline(a, byId.get), isNull);
    });

    test('detachedSubtaskIds keeps inheriting or equal subtasks nested', () {
      final parent = _task('p', DateTime(2026, 12, 9));
      final tasks = [
        parent,
        _task('inherits', null, 'p'),
        _task('same', DateTime(2026, 12, 9), 'p'),
        _task('earlier', DateTime(2026, 12, 2), 'p'),
        _task('orphan', DateTime(2026, 12, 4), 'gone'),
      ];
      final byId = {for (final t in tasks) t.id: t};

      expect(detachedSubtaskIds(tasks, byId.get), {'earlier'});
    });
  });
}
