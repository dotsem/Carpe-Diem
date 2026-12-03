import 'dart:async';

import 'package:carpe_diem/core/undo_redo/unit_of_work.dart';
import 'package:sqflite/sqflite.dart';

class _Ambient {
  DatabaseExecutor? txn;

  _Ambient(this.txn);
}

class SqliteSession implements IUnitOfWork {
  final Database _db;

  SqliteSession(this._db);

  DatabaseExecutor? get _ambient => (Zone.current[this] as _Ambient?)?.txn;

  /// The ambient transaction when inside [run], otherwise the database.
  DatabaseExecutor get executor => _ambient ?? _db;

  @override
  Future<T> run<T>(Future<T> Function() op) {
    if (_ambient != null) return op();
    return _db.transaction((txn) {
      final ambient = _Ambient(txn);
      // why: reads started in run but not awaited (undo/redo listeners) must
      // fall back to the database once the transaction ends, not hit a closed txn
      return runZoned(
        op,
        zoneValues: {this: ambient},
      ).whenComplete(() => ambient.txn = null);
    });
  }
}
