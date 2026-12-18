import 'package:carpe_diem/features/tasks/domain/reorder/task_reorder_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaskReorderUtils.blockRanks', () {
    test('fills the gap around the anchor in order', () {
      final ranks = TaskReorderUtils.blockRanks(
        existingRanks: ['a0', 'a5'],
        anchor: 'a2',
        count: 3,
      );

      expect(ranks, hasLength(3));
      expect(ranks.first.compareTo('a0'), greaterThan(0));
      expect(ranks.last.compareTo('a5'), lessThan(0));
      expect([...ranks]..sort(), ranks);
      expect(ranks.toSet(), hasLength(3));
    });

    test('ignores existing order and works on unsorted input', () {
      final ranks = TaskReorderUtils.blockRanks(
        existingRanks: ['a9', 'a1', 'a5'],
        anchor: 'a6',
        count: 2,
      );

      expect(ranks.every((r) => r.compareTo('a5') > 0), isTrue);
      expect(ranks.every((r) => r.compareTo('a9') < 0), isTrue);
    });

    test('places the block after the last rank at the bottom', () {
      final ranks = TaskReorderUtils.blockRanks(
        existingRanks: ['a0', 'a1'],
        anchor: 'a2',
        count: 2,
      );

      expect(ranks.every((r) => r.compareTo('a1') > 0), isTrue);
      expect(ranks.first.compareTo(ranks.last), lessThan(0));
    });

    test('works in an empty target list', () {
      final ranks = TaskReorderUtils.blockRanks(
        existingRanks: const <String>[],
        anchor: 'a0',
        count: 2,
      );

      expect(ranks, hasLength(2));
      expect(ranks.first.compareTo(ranks.last), lessThan(0));
    });
  });
}
