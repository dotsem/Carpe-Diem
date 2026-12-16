import 'package:carpe_diem/core/undo_redo/command.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_delete.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/labels/data/models/label.dart';

class LabelRepository extends ILabelRepository
    implements UndoableDeleteRepository {
  final SqliteSession session;

  LabelRepository(this.session);

  @override
  Future<List<Label>> getAll() async {
    final maps = await session.executor.query('labels', orderBy: 'name ASC');
    return maps.map(Label.fromMap).toList();
  }

  @override
  Future<Label?> getById(String id) async {
    final maps = await session.executor.query(
      'labels',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Label.fromMap(maps.first);
  }

  @override
  Future<void> insert(Label label) async {
    await session.executor.insert('labels', label.toMap());
  }

  @override
  Future<void> update(Label label) async {
    final map = label.toMap();
    map.remove('id');
    await session.executor.update(
      'labels',
      map,
      where: 'id = ?',
      whereArgs: [label.id],
    );
  }

  @override
  Future<Future<void> Function()> deleteWithUndo(String id) =>
      SqliteDelete(session).label(id, delete);

  @override
  Future<void> delete(String id) async {
    await session.executor.delete('labels', where: 'id = ?', whereArgs: [id]);
  }
}
