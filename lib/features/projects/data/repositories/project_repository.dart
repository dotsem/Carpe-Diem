import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_delete.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/projects/data/models/project.dart';

class ProjectRepository extends IProjectRepository
    implements UndoableDeleteRepository {
  final SqliteSession session;

  ProjectRepository(this.session);

  @override
  Future<List<Project>> getAll() async {
    final maps = await session.executor.query(
      'projects',
      orderBy:
          "isUrgent DESC, CASE WHEN sortOrder = '' THEN '~' ELSE sortOrder END ASC, createdAt DESC",
    );

    final projects = <Project>[];
    for (final map in maps) {
      final id = map['id']! as String;
      final labelIds = await _getLabelIds(id);
      projects.add(Project.fromMap(map, labelIds: labelIds));
    }
    return projects;
  }

  @override
  Future<Project?> getById(String id) async {
    final maps = await session.executor.query(
      'projects',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;

    final labelIds = await _getLabelIds(id);
    return Project.fromMap(maps.first, labelIds: labelIds);
  }

  @override
  Future<void> insert(Project project) async {
    await session.run(() async {
      final txn = session.executor;
      final map = project.toMap();
      map['updatedAt'] ??= project.createdAt.toIso8601String();
      await txn.insert('projects', map);
      for (final labelId in project.labelIds) {
        final labelExists = (await txn.rawQuery(
          'SELECT 1 FROM labels WHERE id = ?',
          [labelId],
        )).isNotEmpty;
        if (labelExists) {
          await txn.insert('project_labels', {
            'projectId': project.id,
            'labelId': labelId,
          });
        }
      }
    });
  }

  @override
  Future<void> update(Project project) async {
    await session.run(() async {
      final txn = session.executor;
      final map = project.toMap();
      map.remove('id');
      map['updatedAt'] = DateTime.now().toIso8601String();
      await txn.update(
        'projects',
        map,
        where: 'id = ?',
        whereArgs: [project.id],
      );

      // Update labels: simplest is to delete all and re-insert
      await txn.delete(
        'project_labels',
        where: 'projectId = ?',
        whereArgs: [project.id],
      );
      for (final labelId in project.labelIds) {
        final labelExists = (await txn.rawQuery(
          'SELECT 1 FROM labels WHERE id = ?',
          [labelId],
        )).isNotEmpty;
        if (labelExists) {
          await txn.insert('project_labels', {
            'projectId': project.id,
            'labelId': labelId,
          });
        }
      }
    });
  }

  @override
  Future<Future<void> Function()> deleteWithUndo(String id) =>
      SqliteDelete(session).project(id, delete);

  @override
  Future<void> delete(String id) async {
    // project_labels will be deleted via CASCADE
    await session.executor.delete('projects', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<String>> _getLabelIds(String projectId) async {
    final maps = await session.executor.query(
      'project_labels',
      where: 'projectId = ?',
      columns: ['labelId'],
      whereArgs: [projectId],
    );
    return maps.map((m) => m['labelId']! as String).toList();
  }
}
