import 'package:carpe_diem/core/constants/tag_icon_constants.dart';
import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:carpe_diem/features/common/data/repositories/interfaces.dart';
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TagIconRepository implements ITagIconRepository {
  final SqliteSession session;

  TagIconRepository(this.session);

  @override
  Future<Map<String, IconData>> getAllIconDatas() async {
    final List<Map<String, dynamic>> maps = await session.executor.query(
      'tag_icons',
    );
    final result = <String, IconData>{};
    for (final map in maps) {
      final name = map['tag_name'] as String;
      final codePoint = map['icon_code_point'] as int;
      result[name] = availableIconMap[codePoint] ?? Icons.tag;
    }
    return result;
  }

  @override
  Future<void> setIconDataForTag(String tagName, IconData iconData) async {
    final cleanName = tagName.trim().toLowerCase();
    await session.executor.insert('tag_icons', {
      'tag_name': cleanName,
      'icon_code_point': iconData.codePoint,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteIconDataForTag(String tagName) async {
    final cleanName = tagName.trim().toLowerCase();
    await session.executor.delete(
      'tag_icons',
      where: 'tag_name = ?',
      whereArgs: [cleanName],
    );
  }
}
