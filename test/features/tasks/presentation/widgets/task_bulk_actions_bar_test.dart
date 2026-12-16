import 'package:carpe_diem/core/undo_redo/undo_redo_provider.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/common/presentation/widgets/dialogs/custom_date_picker_dialog.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_state.dart';
import 'package:carpe_diem/features/tasks/presentation/widgets/task_bulk_actions_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_repositories.dart';
import '../../../../helpers/task_test_helpers.dart';
import '../../../../helpers/widget_test_notifiers.dart';

class _RecordingTaskNotifier extends TestTaskNotifier {
  final deleted = <Task>[];

  _RecordingTaskNotifier(super.initial);

  @override
  Future<void> deleteTask(Task task, {bool deleteSubtasks = true}) async {
    deleted.add(task);
  }
}

void main() {
  group('TaskBulkActionsBar', () {
    final parent = Task(
      id: 'parent',
      title: 'Parent',
      createdAt: DateTime(2026),
    );
    final child = Task(
      id: 'child',
      title: 'Child',
      parentId: 'parent',
      createdAt: DateTime(2026),
    );
    setUpAll(() => registerFallbackValue(parent));

    TestTaskRepositories repositoriesFor(Map<String, Task> rows) {
      final repositories = TestTaskRepositories()..setupDefaultStubs();
      final repo = repositories.mockTaskRepo;
      when(() => repo.getById(any())).thenAnswer(
        (invocation) async => rows[invocation.positionalArguments.single],
      );
      when(() => repo.update(any())).thenAnswer((invocation) async {
        final task = invocation.positionalArguments.single as Task;
        rows[task.id] = task;
      });
      return repositories;
    }

    Future<_RecordingTaskNotifier> pumpBar(
      WidgetTester tester, {
      required List<String> selected,
      required VoidCallback onActionCompleted,
      List<Task>? tasks,
      TestTaskRepositories? repositories,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1400, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final listedTasks = tasks ?? [parent, child];
      final notifier = _RecordingTaskNotifier(
        TaskState(currentDate: DateTime(2026), tasks: listedTasks),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            if (repositories != null)
              ...repositories.providerOverrides
            else ...[
              taskRepositoryProvider.overrideWithValue(MockTaskRepository()),
              taskProvider.overrideWith(() => notifier),
            ],
          ],
          child: MaterialApp(
            home: Scaffold(
              body: TaskBulkActionsBar(
                selectedTaskIds: selected,
                tasks: listedTasks,
                onClearSelection: () {},
                onActionCompleted: onActionCompleted,
              ),
            ),
          ),
        ),
      );
      return notifier;
    }

    testWidgets('a planned date drives shortcuts for a mixed selection', (
      tester,
    ) async {
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final nextDay = DateTime(now.year, now.month, now.day + 2);
      final plannedParent = parent.copyWith(scheduledDate: tomorrow);
      final rows = {parent.id: plannedParent, child.id: child};
      final selected = [parent.id, child.id];
      await pumpBar(
        tester,
        selected: selected,
        tasks: [plannedParent, child],
        onActionCompleted: selected.clear,
        repositories: repositoriesFor(rows),
      );

      expect(find.text('Next Day'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Tomorrow'), findsNothing);
      await tester.tap(find.text('Next Day'));
      await tester.pumpAndSettle();

      expect(rows.values.map((task) => task.scheduledDate), [nextDay, nextDay]);
      expect(selected, isEmpty);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TaskBulkActionsBar)),
      );
      await container.read(undoRedoProvider.notifier).undo();
      expect(rows.values, [plannedParent, child]);
    });

    testWidgets('replan uses the dates and selection captured by the picker', (
      tester,
    ) async {
      final today = DateTime.now().normalize;
      final first = parent.copyWith(scheduledDate: DateTime(2026));
      final second = child.copyWith(scheduledDate: DateTime(2026, 1, 2));
      final rows = {first.id: first, second.id: second};
      final selected = [first.id, second.id];
      await pumpBar(
        tester,
        selected: selected,
        tasks: [first, second],
        onActionCompleted: selected.clear,
        repositories: repositoriesFor(rows),
      );

      expect(find.text('Today'), findsNothing);
      expect(find.text('Next Day'), findsNothing);
      await tester.tap(find.text('Replan…'));
      await tester.pumpAndSettle();
      final picker = find.byType(CustomDatePickerDialog);
      expect(tester.widget<CustomDatePickerDialog>(picker).initialDate, today);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(rows.values, [first, second]);
      expect(selected, [first.id, second.id]);

      await tester.tap(find.text('Replan…'));
      await tester.pumpAndSettle();
      selected.removeLast();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(rows.values.map((task) => task.scheduledDate), [today, today]);
      expect(selected, isEmpty);
    });

    testWidgets('times on one planned day produce one shortcut to today', (
      tester,
    ) async {
      final now = DateTime.now();
      await pumpBar(
        tester,
        selected: [parent.id, child.id],
        tasks: [
          parent.copyWith(
            scheduledDate: DateTime(now.year, now.month, now.day - 1),
          ),
          child.copyWith(
            scheduledDate: DateTime(now.year, now.month, now.day - 1, 18),
          ),
        ],
        onActionCompleted: () {},
      );

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Next Day'), findsNothing);
      expect(find.text('Replan…'), findsNothing);
    });

    testWidgets('single delete warns about subtasks and deletes on confirm', (
      tester,
    ) async {
      var completed = 0;
      final notifier = await pumpBar(
        tester,
        selected: ['parent'],
        onActionCompleted: () => completed++,
      );

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Are you sure you want to delete this task and its 1 subtask?',
        ),
        findsOneWidget,
      );
      expect(notifier.deleted, isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(notifier.deleted, [parent]);
      expect(completed, 1);
    });

    testWidgets('single delete of a task that left the list does nothing', (
      tester,
    ) async {
      final notifier = await pumpBar(
        tester,
        selected: ['gone'],
        onActionCompleted: () {},
      );

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Are you sure'), findsNothing);
      expect(notifier.deleted, isEmpty);
    });
  });
}
