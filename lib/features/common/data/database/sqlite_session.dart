import 'dart:async';

import 'package:carpe_diem/core/undo_redo/unit_of_work.dart';
import 'package:sqflite/sqflite.dart';

class SqliteSession implements IUnitOfWork {
  SqliteSession(this._db);

  final Database _db;

  /// The ambient transaction when inside [run], otherwise the database.
  DatabaseExecutor get executor =>
      Zone.current[this] as DatabaseExecutor? ?? _db;

  @override
  Future<T> run<T>(Future<T> Function() op) => Zone.current[this] != null
      ? op()
      : _db.transaction((txn) => runZoned(op, zoneValues: {this: txn}));
}
