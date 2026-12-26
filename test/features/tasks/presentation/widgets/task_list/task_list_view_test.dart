import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_state.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/task_test_helpers.dart';
import '../../../../../helpers/widget_test_notifiers.dart';

class _MutableTaskNotifier extends TestTaskNotifier {
  _MutableTaskNotifier(super.initial);

  void replaceUnscheduled(List<Task> tasks) =>
      state = state.copyWith(unscheduledTasks: tasks);
}

void main() {
  group('TaskListView', () {
    late _MutableTaskNotifier notifier;
    late ValueNotifier<List<Task>> visibleTasks;

    Future<void> pumpList(
      WidgetTester tester, {
      required List<Task> tasks,
      Map<String, FocusNode>? itemFocusNodes,
      bool asParentContainers = false,
      ValueChanged<List<String>>? onOrderedIdsChanged,
    }) async {
      final repositories = TestTaskRepositories()..setupDefaultStubs();
      visibleTasks = ValueNotifier(tasks);
      addTearDown(visibleTasks.dispose);
      notifier = _MutableTaskNotifier(
        TaskState(currentDate: DateTime(2026), tasks: tasks),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...repositories.providerOverrides,
            taskProvider.overrideWith(() => notifier),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: visibleTasks,
                builder: (_, tasks, _) => TaskListView(
                  tasks: tasks,
                  itemFocusNodes: itemFocusNodes,
                  asParentContainers: asParentContainers,
                  onOrderedIdsChanged: onOrderedIdsChanged,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('disposes focus nodes of tasks that left the list', (
      tester,
    ) async {
      final kept = createTestTask(id: 'kept', title: 'Kept');
      final removed = createTestTask(id: 'removed', title: 'Removed');
      final nodes = <String, FocusNode>{};
      addTearDown(() {
        for (final node in nodes.values) {
          node.dispose();
        }
      });

      await pumpList(tester, tasks: [kept, removed], itemFocusNodes: nodes);
      final keptNode = nodes['kept'];
      final removedNode = nodes['removed']!..requestFocus();
      await tester.pumpAndSettle();

      visibleTasks.value = [kept];
      await tester.pumpAndSettle();

      expect(nodes, {'kept': keptNode});
      expect(() => removedNode.addListener(() {}), throwsFlutterError);

      visibleTasks.value = [];
      await tester.pumpAndSettle();
      expect(nodes, isEmpty);

      visibleTasks.value = [kept, removed];
      await tester.pumpAndSettle();
      expect(nodes.keys, unorderedEquals(['kept', 'removed']));
    });

    testWidgets('rebuilds for subtask changes but not for unrelated tasks', (
      tester,
    ) async {
      final tasks = [
        createTestTask(id: 'parent', title: 'Parent'),
        createTestTask(id: 'child', title: 'Child', parentId: 'parent'),
      ];
      var builds = 0;
      await pumpList(
        tester,
        tasks: tasks,
        asParentContainers: true,
        onOrderedIdsChanged: (_) => builds++,
      );
      builds = 0;

      notifier.replaceUnscheduled([
        createTestTask(id: 'unrelated', title: 'Unrelated'),
      ]);
      await tester.pumpAndSettle();
      expect(builds, 0);

      notifier.replaceUnscheduled([
        createTestTask(id: 'child2', title: 'Child 2', parentId: 'parent'),
      ]);
      await tester.pumpAndSettle();
      expect(builds, 1);
    });

    testWidgets('includes done IDs in focus order only while expanded', (
      tester,
    ) async {
      final tasks = [
        createTestTask(id: 'active', title: 'Active task'),
        createTestTask(
          id: 'done',
          title: 'Completed task',
          status: TaskStatus.done,
        ),
      ];
      var orderedIds = <String>[];

      await pumpList(
        tester,
        tasks: tasks,
        onOrderedIdsChanged: (ids) => orderedIds = ids,
      );
      expect(orderedIds, ['active']);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(orderedIds, ['active', 'done']);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(orderedIds, ['active']);
    });
  });
}
