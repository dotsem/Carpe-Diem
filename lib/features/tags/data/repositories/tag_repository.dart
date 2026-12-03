import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:carpe_diem/features/tags/data/models/tag.dart';

class TagRepository extends ITagRepository {
  final SqliteSession session;

  TagRepository(this.session);

  @override
  Future<List<Tag>> getAll() async {
    final List<Map<String, dynamic>> maps = await session.executor.query(
      'tags',
    );
    return List.generate(maps.length, (i) => Tag.fromMap(maps[i]));
  }

  @override
  Future<Tag?> getById(String id) async {
    final List<Map<String, dynamic>> maps = await session.executor.query(
      'tags',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Tag.fromMap(maps.first);
  }

  @override
  Future<void> insert(Tag tag) async {
    await session.executor.insert('tags', tag.toMap());
  }

  @override
  Future<void> update(Tag tag) async {
    await session.executor.update(
      'tags',
      tag.toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  @override
  Future<void> delete(String id) async {
    await session.executor.delete('tags', where: 'id = ?', whereArgs: [id]);
  }
}
