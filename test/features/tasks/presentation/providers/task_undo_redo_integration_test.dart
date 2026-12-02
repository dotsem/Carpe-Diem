import 'dart:async';

import 'package:carpe_diem/core/undo_redo/undo_redo_provider.dart';
import 'package:carpe_diem/features/tasks/data/models/subtask_completion_conflict.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_bulk_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_completion_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_schedule_actions.dart';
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

  group('Task Undo/Redo Integration Registrars', () {
    late TestTaskRepositories repos;
    late MockTaskRepository mockTaskRepo;
    late ProviderContainer container;

    setUp(() {
      repos = TestTaskRepositories();
      repos.setupDefaultStubs();
      mockTaskRepo = repos.mockTaskRepo;
      container = repos.createContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('concurrent updates undo to the first update', () async {
      final original = createTestTask(title: 'Original');
      final first = original.copyWith(title: 'First');
      final second = original.copyWith(title: 'Second');
      final rows = <String, Task>{original.id: original};
      final firstWrite = Completer<void>();
      final releaseFirstWrite = Completer<void>();
      var updateCount = 0;
      when(() => mockTaskRepo.getById(any())).thenAnswer(
        (invocation) async => rows[invocation.positionalArguments.first],
      );
      when(() => mockTaskRepo.update(any())).thenAnswer((invocation) async {
        final task = invocation.positionalArguments.first as Task;
        if (updateCount++ == 0) {
          firstWrite.complete();
          await releaseFirstWrite.future;
        }
        rows[task.id] = task;
      });

      final notifier = container.read(taskProvider.notifier);
      final undoRedo = container.read(undoRedoProvider.notifier);
      final firstUpdate = notifier.updateTask(first);
      await firstWrite.future;
      final secondUpdate = notifier.updateTask(second);
      releaseFirstWrite.complete();
      await Future.wait([firstUpdate, secondUpdate]);

      expect(rows[original.id]?.title, 'Second');
      expect(undoRedo.state.undoStack, hasLength(2));
      await undoRedo.undo();
      expect(rows[original.id]?.title, 'First');
    });

    test('bulk schedule builds from the database, not stale state', () async {
      final original = createTestTask(title: 'Original');
      final rows = <String, Task>{original.id: original};
      when(() => mockTaskRepo.getById(any())).thenAnswer(
        (invocation) async => rows[invocation.positionalArguments.first],
      );
      when(() => mockTaskRepo.update(any())).thenAnswer((invocation) async {
        final task = invocation.positionalArguments.first as Task;
        rows[task.id] = task;
      });
      // simulates a refresh that has not caught up with the last write yet
      when(mockTaskRepo.getUnscheduled).thenAnswer((_) async => [original]);

      final notifier = container.read(taskProvider.notifier);
      await notifier.refreshAll();
      await notifier.updateTask(original.copyWith(title: 'Renamed'));
      await notifier.scheduleTasksForDate([original.id], DateTime(2026, 12, 2));

      expect(rows[original.id]?.title, 'Renamed');
      expect(rows[original.id]?.scheduledDate, DateTime(2026, 12, 2));
    });

    test(
      'reorderTask and bulkReorderTasks register commands and undo/redo cleanly',
      () async {
        final task = createTestTask(
          title: 'T1',
        ).copyWith(sortOrder: '0|i00000:');
        when(() => mockTaskRepo.update(any())).thenAnswer((_) async => {});
        when(() => mockTaskRepo.getById('t1')).thenAnswer((_) async => task);

        final notifier = container.read(taskProvider.notifier);
        final undoRedo = container.read(undoRedoProvider.notifier);

        await notifier.reorderTask(task, '0|i00005:');
        verify(() => mockTaskRepo.update(any())).called(1);
        expect(undoRedo.state.canUndo, isTrue);

        await undoRedo.undo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(1);

        await undoRedo.redo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(1);
      },
    );

    test(
      'updateTask with deadline propagation reverts blocker on undo and reapplies on redo',
      () async {
        final blocker = createTestTask(
          id: 'b1',
          deadline: DateTime(2026, 12, 31),
        );
        final taskPrev = createTestTask(
          blockedById: 'b1',
          deadline: DateTime(2026, 12, 31),
        );
        final taskNext = taskPrev.copyWith(deadline: DateTime(2026, 10));

        when(
          () => mockTaskRepo.getById('t1'),
        ).thenAnswer((_) async => taskPrev);
        when(() => mockTaskRepo.getById('b1')).thenAnswer((_) async => blocker);
        when(() => mockTaskRepo.update(any())).thenAnswer((_) async => {});

        final notifier = container.read(taskProvider.notifier);
        final undoRedo = container.read(undoRedoProvider.notifier);

        await notifier.updateTask(taskNext);
        verify(() => mockTaskRepo.update(any())).called(2);

        await undoRedo.undo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(2);

        await undoRedo.redo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(2);
      },
    );

    test(
      'deleteTask cascading subtasks deletes on execute, restores on undo, re-deletes on redo',
      () async {
        final parent = createTestTask(id: 'p1', title: 'Parent');
        final sub = createTestTask(id: 's1', parentId: 'p1', title: 'Sub');

        when(
          () => mockTaskRepo.getByParent('p1'),
        ).thenAnswer((_) async => [sub]);
        when(() => mockTaskRepo.getByParent('s1')).thenAnswer((_) async => []);
        when(() => mockTaskRepo.delete(any())).thenAnswer((_) async => {});
        when(() => mockTaskRepo.insert(any())).thenAnswer((_) async => {});

        final notifier = container.read(taskProvider.notifier);
        final undoRedo = container.read(undoRedoProvider.notifier);

        await notifier.deleteTask(parent);
        verify(() => mockTaskRepo.delete('s1')).called(1);
        verify(() => mockTaskRepo.delete('p1')).called(1);

        await undoRedo.undo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.insert(any())).called(2);

        await undoRedo.redo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.delete('s1')).called(1);
        verify(() => mockTaskRepo.delete('p1')).called(1);
      },
    );

    test(
      'completeParentWithCascade undoes all completions and redoes all',
      () async {
        final parent = createTestTask(id: 'p1', status: TaskStatus.inProgress);
        final sub = createTestTask(id: 's1', parentId: 'p1');
        final conflict = SubtaskCompletionConflict(
          parentTask: parent,
          incompleteSubtasks: [sub],
        );
        when(() => mockTaskRepo.update(any())).thenAnswer((_) async => {});

        final notifier = container.read(taskProvider.notifier);
        final undoRedo = container.read(undoRedoProvider.notifier);

        await notifier.completeParentWithCascade(conflict);
        verify(() => mockTaskRepo.update(any())).called(2);

        await undoRedo.undo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(2);

        await undoRedo.redo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(2);
      },
    );

    test(
      'unScheduleTask with subtasks cascades undo and redo properly',
      () async {
        final parent = createTestTask(
          id: 'p1',
          scheduledDate: DateTime(2026, 8),
        );
        final sub = createTestTask(
          id: 's1',
          parentId: 'p1',
          scheduledDate: DateTime(2026, 8),
        );

        when(
          () => mockTaskRepo.getByParent('p1'),
        ).thenAnswer((_) async => [sub]);
        when(() => mockTaskRepo.getByParent('s1')).thenAnswer((_) async => []);
        when(() => mockTaskRepo.update(any())).thenAnswer((_) async => {});

        final notifier = container.read(taskProvider.notifier);
        final undoRedo = container.read(undoRedoProvider.notifier);

        await notifier.unScheduleTask(
          parent,
          unscheduleChildren: true,
          resetStatus: true,
        );
        verify(() => mockTaskRepo.update(any())).called(2);

        await undoRedo.undo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(2);

        await undoRedo.redo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.update(any())).called(2);
      },
    );

    test('bulkUpdateTasks executes compound undo and redo', () async {
      final t1 = createTestTask();
      when(() => mockTaskRepo.getById('t1')).thenAnswer((_) async => t1);
      when(() => mockTaskRepo.update(any())).thenAnswer((_) async => {});

      final notifier = container.read(taskProvider.notifier);
      final undoRedo = container.read(undoRedoProvider.notifier);

      await notifier.bulkUpdateTasks(
        taskIds: ['t1'],
        updateUrgent: true,
        isUrgent: true,
      );
      verify(() => mockTaskRepo.update(any())).called(1);

      await undoRedo.undo();
      await Future<void>.delayed(Duration.zero);
      verify(() => mockTaskRepo.update(any())).called(1);

      await undoRedo.redo();
      await Future<void>.delayed(Duration.zero);
      verify(() => mockTaskRepo.update(any())).called(1);
    });

    test(
      'bulkDeleteTasks executes compound delete, re-inserts on undo, re-deletes on redo',
      () async {
        final t1 = createTestTask();
        when(() => mockTaskRepo.getById('t1')).thenAnswer((_) async => t1);
        when(() => mockTaskRepo.getByParent('t1')).thenAnswer((_) async => []);
        when(() => mockTaskRepo.delete(any())).thenAnswer((_) async => {});
        when(() => mockTaskRepo.insert(any())).thenAnswer((_) async => {});

        final notifier = container.read(taskProvider.notifier);
        final undoRedo = container.read(undoRedoProvider.notifier);

        await notifier.bulkDeleteTasks(taskIds: ['t1']);
        verify(() => mockTaskRepo.delete('t1')).called(1);

        await undoRedo.undo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.insert(any())).called(1);

        await undoRedo.redo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.delete('t1')).called(1);
      },
    );

    test(
      'importTasksFromMarkdown executes compound insert, deletes on undo, re-inserts on redo',
      () async {
        when(() => mockTaskRepo.insert(any())).thenAnswer((_) async => {});
        when(() => mockTaskRepo.delete(any())).thenAnswer((_) async => {});

        final notifier = container.read(taskProvider.notifier);
        final undoRedo = container.read(undoRedoProvider.notifier);

        await notifier.importTasksFromMarkdown(
          markdown: '- [ ] Import Task 1\n- [ ] Import Task 2',
          projectId: null,
        );
        verify(() => mockTaskRepo.insert(any())).called(2);

        await undoRedo.undo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.delete(any())).called(2);

        await undoRedo.redo();
        await Future<void>.delayed(Duration.zero);
        verify(() => mockTaskRepo.insert(any())).called(2);
      },
    );
  });
}
