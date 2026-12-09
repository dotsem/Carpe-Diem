import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/core/undo_redo/undo_redo_provider.dart';
import 'package:carpe_diem/features/common/data/database/database_helper.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:carpe_diem/features/common/presentation/providers/repository_providers.dart';
import 'package:carpe_diem/features/tags/data/models/tag.dart';
import 'package:carpe_diem/features/tags/data/repositories/tag_icon_repository.dart';
import 'package:carpe_diem/features/tags/data/repositories/tag_repository.dart';
import 'package:carpe_diem/features/tags/presentation/utils/delete_tag_command.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/repositories/task_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _SqlCommand implements Command {
  final TagRepository tagRepo;
  final String id;
  bool failExecute = false;
  bool failUndo = false;

  _SqlCommand(SqliteSession session, this.id)
    : tagRepo = TagRepository(session);

  @override
  String get description => id;

  @override
  Future<void> execute() async {
    await tagRepo.insert(Tag(id: id, name: id));
    if (failExecute) throw StateError('execute $id');
  }

  @override
  Future<void> undo() async {
    await tagRepo.delete(id);
    if (failUndo) throw StateError('undo $id');
  }
}

class _FailingTaskRepository extends TaskRepository {
  int updates = 0;

  _FailingTaskRepository(super.session);

  @override
  Future<void> update(Task task) async {
    await super.update(task);
    if (++updates == 2) throw StateError('task update');
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late SqliteSession session;
  late ProviderContainer container;
  late UndoRedoNotifier notifier;

  setUp(() async {
    db = await DatabaseHelper(dbPath: inMemoryDatabasePath).database;
    session = SqliteSession(db);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sqliteSessionProvider.overrideWithValue(session),
      ],
    );
    notifier = container.read(undoRedoProvider.notifier);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<Map<String, Object?>>> tags() => db.query('tags', orderBy: 'id');

  Future<Map<String, List<Map<String, Object?>>>> snapshot() async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name",
    );
    final rows = <String, List<Map<String, Object?>>>{};
    for (final table in tables) {
      final name = table['name']! as String;
      rows[name] = await db.query(name, orderBy: 'rowid');
    }
    return rows;
  }

  test('failed third compound child rolls back tables and stacks', () async {
    final first = _SqlCommand(session, 'one');
    final second = _SqlCommand(session, 'two');
    final third = _SqlCommand(session, 'three')..failExecute = true;
    final before = await snapshot();
    await expectLater(
      notifier.execute(CompoundCommand([first, second, third], 'compound')),
      throwsStateError,
    );
    expect(await snapshot(), before);
    expect(notifier.state.undoStack, isEmpty);
    expect(notifier.state.redoStack, isEmpty);
  });

  test('failed undo rolls back tables and stacks', () async {
    final cmd = _SqlCommand(session, 'one');
    await notifier.execute(cmd);
    cmd.failUndo = true;
    final before = await tags();
    await expectLater(notifier.undo(), throwsStateError);
    expect(await tags(), before);
    expect(notifier.state.undoStack, [cmd]);
    expect(notifier.state.redoStack, isEmpty);
  });

  test('failed redo rolls back tables and stacks', () async {
    final cmd = _SqlCommand(session, 'one');
    await notifier.execute(cmd);
    await notifier.undo();
    cmd.failExecute = true;
    final before = await tags();
    await expectLater(notifier.redo(), throwsStateError);
    expect(await tags(), before);
    expect(notifier.state.undoStack, isEmpty);
    expect(notifier.state.redoStack, [cmd]);
  });

  test('failed second jump step rolls back tables and stacks', () async {
    final commands = [
      _SqlCommand(session, 'one'),
      _SqlCommand(session, 'two'),
      _SqlCommand(session, 'three'),
    ];
    for (final cmd in commands) {
      await notifier.execute(cmd);
    }
    commands[1].failUndo = true;
    final before = await tags();
    await expectLater(notifier.jumpTo(commands.first), throwsStateError);
    expect(await tags(), before);
    expect(notifier.state.undoStack, commands);
    expect(notifier.state.redoStack, isEmpty);
  });

  test('builder read and command write share the transaction', () async {
    final before = await tags();
    await expectLater(
      notifier.run(() async {
        await session.executor.insert('tags', {
          'id': 'builder',
          'name': 'builder',
        });
        expect(
          (await TagRepository(session).getById('builder'))?.name,
          'builder',
        );
        return _SqlCommand(session, 'command')..failExecute = true;
      }),
      throwsStateError,
    );
    expect(await tags(), before);
    expect(notifier.state.undoStack, isEmpty);
  });

  test('failed task update restores tag, icon and all task titles', () async {
    const tag = Tag(id: 'work', name: 'work');
    final tagRepo = TagRepository(session);
    final iconRepo = TagIconRepository(session);
    final taskRepo = _FailingTaskRepository(session);
    await tagRepo.insert(tag);
    await iconRepo.setIconDataForTag('work', Icons.work);
    for (final id in ['one', 'two']) {
      await taskRepo.insert(
        Task(
          id: id,
          title: '$id #work',
          tagIds: const ['work'],
          createdAt: DateTime(2026),
        ),
      );
    }
    final originalTasks = await db.query('tasks', orderBy: 'id');
    final originalIcons = await db.query('tag_icons', orderBy: 'tag_name');
    await expectLater(
      notifier.execute(
        DeleteTagCommand(
          tagRepo: tagRepo,
          iconRepo: iconRepo,
          taskRepo: taskRepo,
          tag: tag,
        ),
      ),
      throwsStateError,
    );
    expect(await tagRepo.getById(tag.id), tag);
    expect(await db.query('tag_icons', orderBy: 'tag_name'), originalIcons);
    expect(await db.query('tasks', orderBy: 'id'), originalTasks);
    expect(notifier.state.undoStack, isEmpty);
  });

  test(
    'queued operation after rollback commits and clears processing',
    () async {
      final failed = _SqlCommand(session, 'failed')..failExecute = true;
      final success = _SqlCommand(session, 'success');
      final first = notifier.execute(failed);
      final second = notifier.execute(success);
      await expectLater(first, throwsStateError);
      await second;
      expect((await tags()).where((row) => row['id'] == 'failed'), isEmpty);
      expect(
        (await tags()).where((row) => row['id'] == 'success'),
        hasLength(1),
      );
      expect(notifier.state.undoStack, [success]);
      expect(notifier.state.isProcessing, isFalse);
    },
  );
}
