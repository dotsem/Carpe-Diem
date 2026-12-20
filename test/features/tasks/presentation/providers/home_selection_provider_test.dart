import 'package:carpe_diem/features/tasks/presentation/providers/home_selection_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/selected_date_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_layout_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/task_test_helpers.dart';

void main() {
  group('homeSelection', () {
    late ProviderContainer container;
    final a = createTestTask(id: 'a');
    final b = createTestTask(id: 'b');
    final c = createTestTask(id: 'c');

    setUp(() {
      final repos = TestTaskRepositories()..setupDefaultStubs();
      container = repos.createContainer();
      container.listen(homeSelectionProvider, (_, _) {});
    });

    tearDown(() => container.dispose());

    HomeSelectionNotifier notifier() =>
        container.read(homeSelectionProvider.notifier);

    void toggle(String id, {bool shift = false}) => notifier().toggle(
      [a, b, c].firstWhere((t) => t.id == id),
      orderedIds: const ['a', 'b', 'c'],
      allTasks: [a, b, c],
      isShiftPressed: shift,
    );

    test('shift selects the range from the last toggled task', () {
      toggle('a');
      toggle('c', shift: true);

      expect(container.read(homeSelectionProvider), {'a', 'b', 'c'});
    });

    test('clears when the planner date changes', () {
      toggle('a');
      container
          .read(selectedDateProvider.notifier)
          .select(DateTime.now().add(const Duration(days: 1)));

      expect(container.read(homeSelectionProvider), isEmpty);
    });

    test('clears when the layout changes', () async {
      toggle('a');
      await container.read(taskLayoutProvider.notifier).toggleLayout();

      expect(container.read(homeSelectionProvider), isEmpty);
    });
  });
}
