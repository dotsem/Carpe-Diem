import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_state.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_list/task_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/task_test_helpers.dart';
import '../../../../../helpers/widget_test_notifiers.dart';

void main() {
  group('TaskListView', () {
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
      final repositories = TestTaskRepositories()..setupDefaultStubs();
      var orderedIds = <String>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...repositories.providerOverrides,
            taskProvider.overrideWith(
              () => TestTaskNotifier(
                TaskState(currentDate: DateTime(2026), tasks: tasks),
              ),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: TaskListView(
                tasks: tasks,
                onOrderedIdsChanged: (ids) => orderedIds = ids,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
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
