import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:sqflite/sqflite.dart';

// TODO: remove once soft delete is implemented
typedef _Restore = Future<void> Function(DatabaseExecutor db);

/// Captures the rows SQLite changes during an undoable delete.
/// Temporarily used to implement undo for deletes until soft delete is implemented.
class SqliteDelete {
  final SqliteSession _session;

  SqliteDelete(this._session);

  Future<Future<void> Function()> project(
    String id,
    Future<void> Function(String) delete,
  ) => _delete(
    'projects',
    id,
    delete,
    (db) async => [
      await _captureRows(db, 'project_labels', 'projectId', id),
      await _captureTaskReferences(db, 'projectId', id),
    ],
  );

  Future<Future<void> Function()> label(
    String id,
    Future<void> Function(String) delete,
  ) => _delete(
    'labels',
    id,
    delete,
    (db) async => [
      await _captureRows(
        db,
        'task_labels',
        'labelId',
        id,
        requiredTaskColumn: 'taskId',
      ),
      await _captureRows(db, 'project_labels', 'labelId', id),
    ],
  );

  Future<Future<void> Function()> task(
    String id,
    Future<void> Function(String) delete,
  ) => _delete(
    'tasks',
    id,
    delete,
    (db) async => [
      await _captureRows(db, 'task_labels', 'taskId', id),
      await _captureRows(db, 'task_tags', 'taskId', id),
      await _captureRows(db, 'task_events', 'taskId', id),
      await _captureTaskReferences(db, 'blockedById', id),
    ],
  );

  Future<Future<void> Function()> _delete(
    String table,
    String id,
    Future<void> Function(String) delete,
    Future<List<_Restore>> Function(DatabaseExecutor db) captureRelations,
  ) => _session.run(() async {
    final db = _session.executor;
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id]);
    final row = rows.firstOrNull;
    if (row == null) return () async {};
    final restoreRelations = await captureRelations(db);
    await delete(id);

    return () => _session.run(() async {
      final db = _session.executor;
      final restoredRow = Map<String, Object?>.of(row);
      final blockerId = row['blockedById'];
      if (blockerId != null &&
          blockerId != id &&
          !await _taskExists(db, blockerId)) {
        restoredRow['blockedById'] = null;
      }
      await db.insert(table, restoredRow);
      for (final restore in restoreRelations) {
        await restore(db);
      }
    });
  });

  Future<_Restore> _captureRows(
    DatabaseExecutor db,
    String table,
    String column,
    String id, {
    String? requiredTaskColumn,
  }) async {
    final rows = await db.query(
      table,
      where: '$column = ?',
      whereArgs: [id],
      orderBy: 'rowid',
    );
    Future<void> restore(DatabaseExecutor db) async {
      for (final row in rows) {
        if (requiredTaskColumn != null &&
            !await _taskExists(db, row[requiredTaskColumn])) {
          continue;
        }
        await db.insert(table, row);
      }
    }

    return restore;
  }

  Future<_Restore> _captureTaskReferences(
    DatabaseExecutor db,
    String column,
    String id,
  ) async {
    final tasks = await db.query(
      'tasks',
      columns: ['id'],
      where: '$column = ?',
      whereArgs: [id],
    );
    Future<void> restore(DatabaseExecutor db) async {
      for (final task in tasks) {
        await db.update(
          'tasks',
          {column: id},
          where: 'id = ? AND $column IS NULL',
          whereArgs: [task['id']],
        );
      }
    }

    return restore;
  }

  Future<bool> _taskExists(DatabaseExecutor db, Object? id) async =>
      (await db.rawQuery('SELECT 1 FROM tasks WHERE id = ?', [id])).isNotEmpty;
}
