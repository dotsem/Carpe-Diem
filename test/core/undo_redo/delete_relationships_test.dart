import 'package:carpe_diem/core/undo_redo/undo_redo_provider.dart';
import 'package:carpe_diem/features/common/data/database/database_helper.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/labels/data/models/label.dart';
import 'package:carpe_diem/features/labels/presentation/providers/label_provider.dart';
import 'package:carpe_diem/features/projects/data/models/project.dart';
import 'package:carpe_diem/features/projects/presentation/providers/project_provider.dart';
import 'package:carpe_diem/features/tags/data/models/tag.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/actions/task_bulk_actions.dart';
import 'package:carpe_diem/features/tasks/presentation/providers/task_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late ProviderContainer container;
  late UndoRedoNotifier undo;
  final date = DateTime(2026, 12, 14);
  const label = Label(id: 'label', name: 'Label', color: Colors.blue);
  final project = Project(
    id: 'project',
    name: 'Project',
    color: Colors.blue,
    createdAt: date,
    isActive: false,
    labelIds: [label.id],
  );

  setUp(() async {
    db = await DatabaseHelper(dbPath: inMemoryDatabasePath).database;
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    undo = container.read(undoRedoProvider.notifier);
    await container.read(labelRepositoryProvider).insert(label);
    await container.read(projectRepositoryProvider).insert(project);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Map<String, List<Map<String, Object?>>>> snapshot(
    List<String> tables,
  ) async => {
    for (final table in tables) table: await db.query(table, orderBy: 'rowid'),
  };

  group('Undo SQLite deletes', () {
    test(
      'a failed relationship restore rolls back and can be retried',
      () async {
        final tasks = container.read(taskRepositoryProvider);
        await tasks.insert(
          Task(
            id: project.id,
            title: 'Task',
            createdAt: date,
            projectId: project.id,
          ),
        );
        await container.read(projectProvider.notifier).deleteProject(project);
        const tables = ['projects', 'tasks', 'project_labels'];
        final deleted = await snapshot(tables);
        await db.execute("""
        CREATE TRIGGER reject_project_assignment
        BEFORE UPDATE OF projectId ON tasks
        WHEN NEW.projectId IS NOT NULL
        BEGIN
          SELECT RAISE(ABORT, 'reject project assignment');
        END
      """);

        await expectLater(undo.undo(), throwsA(isA<DatabaseException>()));
        expect(await snapshot(tables), deleted);
        expect(undo.state.canUndo, isTrue);
        expect(undo.state.canRedo, isFalse);

        await db.execute('DROP TRIGGER reject_project_assignment');
        await undo.undo();
        expect((await tasks.getById(project.id))?.projectId, project.id);
      },
    );

    test(
      'restores assignments and timestamps for an inactive project',
      () async {
        final tasks = container.read(taskRepositoryProvider);
        final task = Task(
          id: 'task',
          title: 'Task',
          createdAt: date,
          projectId: project.id,
        );
        await tasks.insert(task);
        const tables = ['projects', 'tasks', 'project_labels', 'task_events'];
        final before = await snapshot(tables);

        await container.read(projectProvider.notifier).deleteProject(project);
        expect((await tasks.getById(task.id))?.projectId, isNull);
        expect(await db.query('projects'), isEmpty);
        final deleted = await snapshot(tables);

        await undo.undo();
        expect((await tasks.getById(task.id))?.projectId, project.id);
        expect(await snapshot(tables), before);

        await undo.redo();
        expect(await snapshot(tables), deleted);
      },
    );

    test('restores direct label links on tasks and projects', () async {
      final tasks = container.read(taskRepositoryProvider);
      final projects = container.read(projectRepositoryProvider);
      final task = Task(
        id: 'task',
        title: 'Task',
        createdAt: date,
        labelIds: [label.id],
      );
      await tasks.insert(task);
      const tables = [
        'labels',
        'tasks',
        'projects',
        'task_labels',
        'project_labels',
      ];
      final before = await snapshot(tables);

      await container.read(labelProvider.notifier).deleteLabel(label.id);
      expect(await db.query('task_labels'), isEmpty);
      expect(await db.query('project_labels'), isEmpty);

      await undo.undo();
      expect((await tasks.getById(task.id))?.labelIds, [label.id]);
      expect((await projects.getById(project.id))?.labelIds, [label.id]);
      expect(await snapshot(tables), before);

      await undo.redo();
      expect(await db.query('task_labels'), isEmpty);
      expect(await db.query('project_labels'), isEmpty);
    });

    for (final ids in [
      ['blocker'],
      ['blocker', 'dependent'],
      ['dependent', 'blocker'],
    ]) {
      test(
        'restores blocker links and original events after deleting $ids',
        () async {
          final tasks = container.read(taskRepositoryProvider);
          const tag = Tag(id: 'tag', name: 'tag');
          await container.read(tagRepositoryProvider).insert(tag);
          final blocker = Task(
            id: 'blocker',
            title: 'Blocker',
            createdAt: date,
            scheduledDate: date,
            labelIds: [label.id],
            tagIds: [tag.id],
          );
          final dependent = Task(
            id: 'dependent',
            title: 'Dependent',
            createdAt: date,
            blockedById: blocker.id,
          );
          await tasks.insert(blocker);
          await tasks.update(blocker.copyWith(status: TaskStatus.inProgress));
          await tasks.insert(dependent);
          final notifier = container.read(taskProvider.notifier);
          final before = await db.query('task_events', orderBy: 'id');
          expect(before, hasLength(2));

          if (ids.length == 1) {
            await notifier.deleteTask(blocker);
            expect((await tasks.getById(dependent.id))?.blockedById, isNull);
          } else {
            await notifier.bulkDeleteTasks(taskIds: ids);
            expect(await tasks.getById(dependent.id), isNull);
          }
          expect(await db.query('task_events'), isEmpty);

          for (var cycle = 0; cycle < 2; cycle++) {
            await undo.undo();
            expect(
              (await tasks.getById(dependent.id))?.blockedById,
              blocker.id,
            );
            expect((await tasks.getById(blocker.id))?.labelIds, [label.id]);
            expect((await tasks.getById(blocker.id))?.tagIds, [tag.id]);
            expect(await db.query('task_events', orderBy: 'id'), before);
            await undo.redo();
            expect(await tasks.getById(blocker.id), isNull);
            expect(await db.query('task_events'), isEmpty);
          }
        },
      );
    }
  });
}
