import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/domain/deadline_sort.dart';
import 'package:flutter_test/flutter_test.dart';

Task _task(String id, [DateTime? deadline]) =>
    Task(id: id, title: id, createdAt: DateTime(2026), deadline: deadline);

void main() {
  group('deadline_sort', () {
    test('orders nearest first, keeps ties stable, puts no deadline last', () {
      final sorted = sortByDeadline([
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
  });
}
