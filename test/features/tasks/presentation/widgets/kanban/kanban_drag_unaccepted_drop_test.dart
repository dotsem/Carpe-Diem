import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_drag_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_board.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/kanban/kanban_column.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/task_test_helpers.dart';

void main() {
  group('kanban drop outside any target', () {
    late TestTaskRepositories repos;
    late ProviderContainer container;
    final now = DateTime.now();
    final task1 = Task(
      id: 't1',
      title: 'Task 1',
      sortOrder: 'a0',
      planSortOrder: 'a0',
      createdAt: now,
    );
    final task2 = Task(
      id: 't2',
      title: 'Task 2',
      sortOrder: 'a1',
      planSortOrder: 'a1',
      createdAt: now,
    );

    setUp(() {
      repos = TestTaskRepositories();
      repos.setupDefaultStubs();
      container = repos.createContainer();
    });

    tearDown(() => container.dispose());

    Future<void> pump(WidgetTester tester, Widget body) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: Scaffold(body: body)),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> dragTo(WidgetTester tester, Offset target) async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Task 1')),
      );
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveTo(target);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('card reappears after dropping on empty space', (tester) async {
      await pump(
        tester,
        Row(
          children: [
            SizedBox(
              width: 300,
              child: KanbanColumn(
                title: 'To Do',
                titleColor: Colors.blue,
                tasks: [task1, task2],
                acceptedStatus: TaskStatus.todo,
                onStatusChange: (_, _) {},
                onContextMenu: (_, _, _) {},
                onEdit: (_) {},
              ),
            ),
            const Expanded(child: SizedBox.expand()),
          ],
        ),
      );
      expect(find.text('Task 1'), findsOneWidget);

      await dragTo(tester, const Offset(600, 300));

      expect(find.text('Task 1'), findsOneWidget);
      expect(container.read(taskDragProvider).draggedTaskId, isNull);
    });

    testWidgets('card reappears after dropping in the gap between columns', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await pump(
        tester,
        KanbanBoard(
          tasks: [task1, task2],
          onStatusChange: (_, _) {},
          onContextMenu: (_, _, _) {},
          onEdit: (_) {},
        ),
      );
      expect(find.text('Task 1'), findsOneWidget);

      final todoColumn = tester.getRect(
        find.ancestor(
          of: find.text('Todo'),
          matching: find.byType(KanbanColumn),
        ),
      );
      await dragTo(tester, Offset(todoColumn.right + 4, todoColumn.center.dy));

      expect(find.text('Task 1'), findsOneWidget);
      expect(container.read(taskDragProvider).draggedTaskId, isNull);
    });
  });
}
