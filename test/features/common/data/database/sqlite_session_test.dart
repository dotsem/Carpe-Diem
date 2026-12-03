import 'package:carpe_diem/features/common/data/database/sqlite_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late SqliteSession session;

  setUp(() async {
    db = await openDatabase(inMemoryDatabasePath, singleInstance: false);
    await db.execute('CREATE TABLE entries (id INTEGER PRIMARY KEY)');
    session = SqliteSession(db);
  });

  tearDown(() => db.close());

  test('rolls back all writes and rethrows', () async {
    await expectLater(
      session.run(() async {
        await session.executor.insert('entries', {'id': 1});
        await session.executor.insert('entries', {'id': 2});
        throw StateError('failed');
      }),
      throwsStateError,
    );
    expect(await db.query('entries'), isEmpty);
  });

  test('nested run joins the outer transaction', () async {
    await expectLater(
      session
          .run(() async {
            await session.run(
              () => session.executor.insert('entries', {'id': 1}),
            );
            throw StateError('failed');
          })
          .timeout(const Duration(seconds: 2)),
      throwsStateError,
    );
    expect(await db.query('entries'), isEmpty);
  });

  test('executor switches with the transaction', () async {
    expect(session.executor, same(db));
    await session.run(() async {
      expect(session.executor, isA<Transaction>());
      expect(session.executor, isNot(same(db)));
    });
    expect(session.executor, same(db));
  });

  test('sessions keep separate ambient transactions', () async {
    final otherDb = await openDatabase(
      inMemoryDatabasePath,
      singleInstance: false,
    );
    addTearDown(otherDb.close);
    await otherDb.execute('CREATE TABLE entries (id INTEGER PRIMARY KEY)');
    final other = SqliteSession(otherDb);

    await expectLater(
      session.run(() async {
        await session.executor.insert('entries', {'id': 1});
        expect(other.executor, same(otherDb));
        await other.run(() => other.executor.insert('entries', {'id': 2}));
        throw StateError('failed');
      }),
      throwsStateError,
    );
    expect(await db.query('entries'), isEmpty);
    expect((await otherDb.query('entries')).single['id'], 2);
  });
}
