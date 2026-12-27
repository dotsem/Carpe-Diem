import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/core/utils/date_time_utils.dart';
import 'package:carpe_diem/features/common/data/database/database_helper.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:carpe_diem/features/history/data/repositories/history_insights_repository.dart';
import 'package:carpe_diem/features/tasks/data/models/task.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:carpe_diem/features/tasks/data/repositories/task_repository.dart';
import 'package:carpe_diem/features/tasks/domain/services/task_completion_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late HistoryInsightsRepository repository;
  late TaskRepository tasks;

  setUp(() async {
    db = await DatabaseHelper(dbPath: inMemoryDatabasePath).database;
    repository = HistoryInsightsRepository(db);
    tasks = TaskRepository(SqliteSession(db));
  });

  tearDown(() => db.close());

  Future<void> addProject(String id) => db.insert('projects', {
    'id': id,
    'name': id,
    'color': 0,
    'createdAt': DateTime(2026).toIso8601String(),
  });

  test('returns completions and open counts grouped by project', () async {
    await addProject('p1');
    await addProject('p2');
    await tasks.insert(
      Task(
        id: 'done',
        title: 'Done',
        projectId: 'p1',
        status: TaskStatus.done,
        completedAt: DateTime(2026, 2, 3),
        createdAt: DateTime(2026),
      ),
    );
    await tasks.insert(
      Task(
        id: 'open-1',
        title: 'Open one',
        projectId: 'p1',
        createdAt: DateTime(2026),
      ),
    );
    await tasks.insert(
      Task(
        id: 'open-2',
        title: 'Open two',
        projectId: 'p2',
        status: TaskStatus.inProgress,
        createdAt: DateTime(2026),
      ),
    );
    await tasks.insert(
      Task(id: 'none', title: 'No project', createdAt: DateTime(2026)),
    );

    final completions = await repository.getCompletionsSince(DateTime(2026));
    final counts = await repository.getOpenCountsByProject();

    expect(completions, [(projectId: 'p1', completedAt: DateTime(2026, 2, 3))]);
    expect(counts, {'p1': 1, 'p2': 1});
  });

  test(
    'tracking start is null without events and then returns earliest',
    () async {
      expect(await repository.getTrackingStart(), isNull);
      await tasks.insert(
        Task(
          id: 'scheduled',
          title: 'Scheduled',
          scheduledDate: DateTime(2026, 3, 4),
          createdAt: DateTime(2026),
        ),
      );
      await db.update('task_events', {
        'at': DateTime(2026, 1, 2).toIso8601String(),
      });

      expect(await repository.getTrackingStart(), DateTime(2026, 1, 2));
    },
  );

  test('creations leave out older tasks and undated done ones', () async {
    Future<void> add(
      String id,
      DateTime createdAt, {
      TaskStatus status = TaskStatus.todo,
      DateTime? completedAt,
    }) => tasks.insert(
      Task(
        id: id,
        title: id,
        status: status,
        createdAt: createdAt,
        completedAt: completedAt,
      ),
    );
    final day = DateTime(2026, 3, 2);
    await add('open', day);
    await add('done', day, status: TaskStatus.done, completedAt: day);
    await add('done-no-date', day, status: TaskStatus.done);
    await add('old', DateTime(2026, 3, 1, 23, 59));

    expect(await repository.getCreationsSince(day), [
      (projectId: null, createdAt: day),
      (projectId: null, createdAt: day),
    ]);
  });

  group('getPlannedTasksSince', () {
    final today = DateTime.now().normalize;
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final nextWeek = DateTime(today.year, today.month, today.day + 7);

    Future<void> addTask(String id, {DateTime? scheduledDate}) => tasks.insert(
      Task(
        id: id,
        title: id,
        scheduledDate: scheduledDate,
        createdAt: DateTime(2026),
      ),
    );

    Future<void> run(Command Function(Task) build, String id) async {
      await build((await tasks.getById(id))!).execute();
    }

    test('keeps the first planned day after a move', () async {
      await addTask('moved', scheduledDate: tomorrow);
      final task = (await tasks.getById('moved'))!;
      await tasks.update(task.copyWith(scheduledDate: nextWeek));

      final row = (await repository.getPlannedTasksSince(today)).single;

      expect(row.plannedDay, tomorrow);
      expect(row.completedAt, isNull);
      expect(row.hasDate, isTrue);
      expect(row.isAutoDated, isFalse);
    });

    test('marks dates set by starting or completing a task', () async {
      await addTask('started');
      await addTask('completed');
      await run(
        (t) => TaskCompletionService.buildStartCommand(repo: tasks, task: t),
        'started',
      );
      await run(
        (t) => TaskCompletionService.buildCompleteCommand(repo: tasks, task: t),
        'completed',
      );

      final rows = await repository.getPlannedTasksSince(today);

      expect(rows.map((r) => r.isAutoDated), [true, true]);
      expect(rows.where((r) => r.completedAt != null), hasLength(1));
    });

    test('a planned task completed later is not automatically dated', () async {
      await addTask('planned', scheduledDate: today);
      await db.update('task_events', {
        'at': DateTime.now()
            .subtract(const Duration(seconds: 5))
            .toIso8601String(),
      });
      await run(
        (t) => TaskCompletionService.buildCompleteCommand(repo: tasks, task: t),
        'planned',
      );

      final row = (await repository.getPlannedTasksSince(
        DateTime(2026),
      )).single;

      expect(row.isAutoDated, isFalse);
      expect(row.completedAt, isNotNull);
    });

    test('keeps the first planned day after a trip to the backlog', () async {
      await addTask('replanned', scheduledDate: tomorrow);
      for (final date in [null, nextWeek]) {
        final task = (await tasks.getById('replanned'))!;
        await tasks.update(task.copyWith(scheduledDate: date));
      }

      final row = (await repository.getPlannedTasksSince(today)).single;

      expect(row.plannedDay, tomorrow);
    });

    for (final status in [TaskStatus.inProgress, TaskStatus.done]) {
      test('a date set by ${status.name} stays automatic after '
          'the task is reopened', () async {
        await addTask('reopened');
        for (final next in [status, TaskStatus.todo]) {
          await run(
            (t) => TaskCompletionService.buildStatusUpdateCommand(
              repo: tasks,
              task: t,
              status: next,
            ),
            'reopened',
          );
        }

        final row = (await repository.getPlannedTasksSince(today)).single;

        expect(row.isAutoDated, isTrue);
        expect(row.hasDate, isTrue);
      });
    }

    test('leaves out tasks that had a date before tracking began', () async {
      await addTask('old', scheduledDate: tomorrow);
      await db.delete('task_events');
      final task = (await tasks.getById('old'))!;
      await tasks.update(task.copyWith(scheduledDate: nextWeek));

      expect(await repository.getPlannedTasksSince(today), isEmpty);
    });

    test('includes tasks planned earlier for a day in the period', () async {
      await addTask('in', scheduledDate: DateTime(2026, 3, 2));
      await addTask('out', scheduledDate: DateTime(2026, 2, 27));
      await db.update('task_events', {
        'at': DateTime(2026, 2, 20).toIso8601String(),
      });

      final rows = await repository.getPlannedTasksSince(DateTime(2026, 3));

      expect(rows.single.plannedDay, DateTime(2026, 3, 2));
    });
  });

  test('open undated tasks leave out dated, done and inactive ones', () async {
    await addProject('active');
    await addProject('inactive');
    await db.update(
      'projects',
      {'isActive': 0},
      where: 'id = ?',
      whereArgs: ['inactive'],
    );
    Future<void> add(
      int day, {
      String? projectId,
      DateTime? scheduledDate,
      TaskStatus status = TaskStatus.todo,
    }) => tasks.insert(
      Task(
        id: '$day',
        title: '$day',
        projectId: projectId,
        scheduledDate: scheduledDate,
        status: status,
        createdAt: DateTime(2026, 1, day),
      ),
    );
    await add(1);
    await add(2, projectId: 'active');
    await add(3, projectId: 'inactive');
    await add(4, scheduledDate: DateTime(2026, 2));
    await add(5, status: TaskStatus.done);

    expect(
      await repository.getOpenUndatedCreatedAt(),
      unorderedEquals([DateTime(2026), DateTime(2026, 1, 2)]),
    );
  });
}
