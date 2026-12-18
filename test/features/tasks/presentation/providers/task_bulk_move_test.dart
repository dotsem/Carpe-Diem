import 'package:carpe_diem/core/undo_redo/undo_redo_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_completion_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/parent_completion_prompt_provider.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_repositories.dart';
import '../../../../helpers/task_test_helpers.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(Task(id: '', title: '', createdAt: DateTime.now()));
  });

  group('bulkMoveTasks', () {
    late TestTaskRepositories repos;
    late MockTaskRepository mockTaskRepo;
    late ProviderContainer container;
    late Map<String, Task> rows;

    void seed(List<Task> tasks) {
      rows = {for (final t in tasks) t.id: t};
      when(() => mockTaskRepo.getById(any())).thenAnswer(
        (invocation) async => rows[invocation.positionalArguments.first],
      );
      when(() => mockTaskRepo.getByParent(any())).thenAnswer(
        (invocation) async => rows.values
            .where((t) => t.parentId == invocation.positionalArguments.first)
            .toList(),
      );
      when(() => mockTaskRepo.update(any())).thenAnswer((invocation) async {
        final task = invocation.positionalArguments.first as Task;
        rows[task.id] = task;
      });
    }

    setUp(() {
      repos = TestTaskRepositories();
      repos.setupDefaultStubs();
      mockTaskRepo = repos.mockTaskRepo;
      container = repos.createContainer();
    });

    tearDown(() => container.dispose());

    test('moves every task to the status and rank as one undo step', () async {
      seed([
        createTestTask(id: 'a', sortOrder: 'a0'),
        createTestTask(id: 'b', status: TaskStatus.review, sortOrder: 'b0'),
      ]);

      await container
          .read(taskProvider.notifier)
          .bulkMoveTasks(
            {'a': 'm1', 'b': 'm2'},
            TaskStatus.inProgress,
            isPlanOrder: true,
          );

      expect(rows['a']!.status, TaskStatus.inProgress);
      expect(rows['b']!.status, TaskStatus.inProgress);
      expect(rows['a']!.sortOrder, 'm1');
      expect(rows['a']!.planSortOrder, 'm1');
      expect(rows['b']!.planSortOrder, 'm2');

      final undoRedo = container.read(undoRedoProvider.notifier);
      await undoRedo.undo();

      expect(rows['a']!.status, TaskStatus.todo);
      expect(rows['a']!.sortOrder, 'a0');
      expect(rows['b']!.status, TaskStatus.review);
      expect(container.read(undoRedoProvider).canUndo, isFalse);
    });

    test('a task already in the status only gets its new rank', () async {
      final doneAt = DateTime(2026, 12);
      seed([
        createTestTask(
          id: 'a',
          status: TaskStatus.done,
          sortOrder: 'a0',
          completedAt: doneAt,
        ),
      ]);

      await container.read(taskProvider.notifier).bulkMoveTasks({
        'a': 'm1',
      }, TaskStatus.done);

      expect(rows['a']!.sortOrder, 'm1');
      expect(rows['a']!.completedAt, doneAt);
    });

    test(
      'prompts once for a parent whose subtasks all moved to done',
      () async {
        seed([
          createTestTask(id: 'p1'),
          createTestTask(id: 's1', parentId: 'p1'),
          createTestTask(id: 's2', parentId: 'p1'),
        ]);

        await container.read(taskProvider.notifier).bulkMoveTasks({
          's1': 'm1',
          's2': 'm2',
        }, TaskStatus.done);

        expect(container.read(parentCompletionPromptProvider)?.id, 'p1');
        verify(() => mockTaskRepo.getByParent('p1')).called(1);
      },
    );

    test('an empty move records nothing', () async {
      seed([]);

      await container
          .read(taskProvider.notifier)
          .bulkMoveTasks(<String, String>{}, TaskStatus.done);

      expect(container.read(undoRedoProvider).canUndo, isFalse);
      verifyNever(() => mockTaskRepo.update(any()));
    });
  });
}
