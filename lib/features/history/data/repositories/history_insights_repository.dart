import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/history/data/models/history_insights.dart';
import 'package:carpe_diem/features/tasks/data/models/task_status.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class HistoryInsightsRepository implements IHistoryInsightsRepository {
  final Database _db;

  HistoryInsightsRepository(this._db);

  @override
  Future<List<Completion>> getCompletionsSince(DateTime since) async {
    final rows = await _db.query(
      'tasks',
      columns: ['projectId', 'completedAt'],
      where: 'status = ? AND completedAt >= ?',
      whereArgs: [TaskStatus.done.index, since.toIso8601String()],
    );
    return [
      for (final r in rows)
        (
          projectId: r['projectId'] as String?,
          completedAt: DateTime.parse(r['completedAt']! as String),
        ),
    ];
  }

  @override
  Future<List<Creation>> getCreationsSince(DateTime since) async {
    final rows = await _db.query(
      'tasks',
      columns: ['projectId', 'createdAt'],
      where: 'createdAt >= ? AND (status != ? OR completedAt IS NOT NULL)',
      whereArgs: [since.toIso8601String(), TaskStatus.done.index],
    );
    return [
      for (final r in rows)
        (
          projectId: r['projectId'] as String?,
          createdAt: DateTime.parse(r['createdAt']! as String),
        ),
    ];
  }

  @override
  Future<Map<String, int>> getOpenCountsByProject() async {
    final rows = await _db.rawQuery(
      'SELECT projectId, COUNT(*) AS count FROM tasks '
      'WHERE status != ? AND projectId IS NOT NULL GROUP BY projectId',
      [TaskStatus.done.index],
    );
    return {
      for (final r in rows)
        r['projectId']! as String: (r['count']! as num).toInt(),
    };
  }

  @override
  Future<DateTime?> getTrackingStart() async {
    final rows = await _db.rawQuery('SELECT MIN(at) AS at FROM task_events');
    final at = rows.first['at'] as String?;
    return at == null ? null : DateTime.parse(at);
  }

  @override
  Future<List<PlannedTask>> getPlannedTasksSince(DateTime since) async {
    // why: a date set by starting or completing a task is logged in the same
    // write as the status change, and the log has no other mark for it
    final rows = await _db.rawQuery(
      '''
      SELECT t.projectId, t.completedAt, t.scheduledDate,
        e.at AS plannedAt, e.toValue AS plannedDay,
        date(e.at) = date(e.toValue) AND EXISTS (
          SELECT 1 FROM task_events s
          WHERE s.taskId = t.id AND s.type = 'status' AND s.toValue != ?
            AND abs(julianday(s.at) - julianday(e.at)) * 86400 <= 1
        ) AS isAutoDated
      FROM tasks t
      JOIN task_events e ON e.id = (
        SELECT id FROM task_events
        WHERE taskId = t.id AND type = 'schedule'
        ORDER BY at ASC, rowid ASC LIMIT 1
      )
      WHERE e.fromValue IS NULL AND e.toValue IS NOT NULL
        AND e.toValue >= ?
        AND (t.status != ? OR t.completedAt IS NOT NULL)
      ''',
      [
        '${TaskStatus.todo.index}',
        since.toIso8601String(),
        TaskStatus.done.index,
      ],
    );
    return [
      for (final r in rows)
        (
          projectId: r['projectId'] as String?,
          plannedAt: DateTime.parse(r['plannedAt']! as String),
          plannedDay: DateTime.parse(r['plannedDay']! as String),
          completedAt: DateTime.tryParse(r['completedAt'] as String? ?? ''),
          hasDate: r['scheduledDate'] != null,
          isAutoDated: r['isAutoDated'] == 1,
        ),
    ];
  }

  @override
  Future<List<DateTime>> getOpenUndatedCreatedAt() async {
    final rows = await _db.rawQuery(
      '''
      SELECT t.createdAt FROM tasks t
      LEFT JOIN projects p ON t.projectId = p.id
      WHERE t.status != ? AND t.scheduledDate IS NULL
        AND (p.isActive IS NULL OR p.isActive = 1)
      ''',
      [TaskStatus.done.index],
    );
    return [for (final r in rows) DateTime.parse(r['createdAt']! as String)];
  }
}
