---
status: done
pr: [167]
depends: []
supersedes: []
superseded_by: []
---

# 0009: Transactional commands

## Why

- **Compound commands can be half applied.** `CompoundCommand.execute` and `undo` run their children one after another, and each child commits on its own. If step 3 of 5 throws, steps 1–2 stay in the database. The command never reaches the undo stack, so the user has no way to undo the partial write. A failed `undo`, `redo`, or a `jumpTo` that fails partway through its N steps leaves the database the same way.
- **The tag commands are compound in all but name.** `DeleteTagCommand` and `UpdateTagCommand` write the tag, its icon and every affected task through separate repo calls. The same partial-write problem applies to them.
- **The UI can render state between two writes.** `refreshAll()` and other providers read while a command is halfway through.
- **It is groundwork for what comes next.** Soft deletes turn every delete into a multi-row update. Sync will later write an outbox row in the same transaction as the data change.

## Scope / Non-goals

In scope:

- Every undo/redo operation (`execute`, `run` including its builder, `undo`, `redo`, `jumpTo`) runs inside one database transaction.
- The repos that commands and builders touch (task, project, label, tag, tag icon) reach the database only through a session that knows about the ambient transaction.

Non-goals:

- **Other database backends.** The app is local-first and SQLite stays the client store. A server database, if it comes, sits behind sync and does not replace these repos. Repos stay SQLite adapters and are not made dialect-neutral.
- **Sync, an outbox or soft deletes.** These are separate roadmap items. This spec only provides the transaction they will join.
- **Savepoints or partial rollback.** A joined inner `run` has no rollback of its own (see Design).
- **Writers outside the queue:** `autoScheduleDeadlines`, settings, history and filter modes. They keep using the database directly and wait for the lock while a command is running.
- **Repos no command touches:** `SettingsRepository`, `HistoryRepository`, `HistoryInsightsRepository`, `FilterModeRepository`. They keep taking `Database`.
- **Changing `Command`, its implementations or any call site.**

## Design

**The contract lives in core and is owned by its consumer.** It sits next to `UndoRedoNotifier`, so `core/undo_redo` never imports sqflite:

```dart
/// Runs [op] as one atomic unit: either every write in it commits, or none do.
/// A call made while another run is active joins that run.
abstract interface class IUnitOfWork {
  Future<T> run<T>(Future<T> Function() op);
}
```

**`SqliteSession implements IUnitOfWork`.** It wraps the `Database` and is the only way the migrated repos reach it:

```dart
class SqliteSession implements IUnitOfWork {
  SqliteSession(this._db);
  final Database _db;

  /// The ambient transaction when inside [run], otherwise the database.
  DatabaseExecutor get executor => Zone.current[this] as DatabaseExecutor? ?? _db;

  @override
  Future<T> run<T>(Future<T> Function() op) => Zone.current[this] != null
      ? op()
      : _db.transaction((txn) => runZoned(op, zoneValues: {this: txn}));
}
```

- **Why a zone and not an explicit parameter.** sqflite has no nested transactions. A call on the root `Database` made while a transaction is open waits for that transaction, which is waiting for the call: a silent deadlock. An ambient executor lets every repo call inside the operation find the `txn`, and `Command`, the builders and every mock stay as they are. Rejected: passing `DatabaseExecutor` through `Command.execute`/`undo`. It puts sqflite into `core`, changes every command, builder and mock, and gains nothing over the zone.
- **The zone key is the session instance**, not a global symbol. Two databases, for example two in-memory DBs in one test, never pick up each other's transaction.
- **Join, don't nest.** Repo methods that open their own transaction today (`TaskRepository.insert/update/updateAll`, `ProjectRepository.insert/update`) call `session.run` instead. On their own they still get a transaction. Inside a command they join the outer one. An exception thrown in a joined `run` that the caller catches does not roll back that inner part. No caller catches today. Rejected: savepoints. Nothing needs them yet.
- **Repos read through `executor` too, not only write.** The tag commands call `taskRepo.getAll` and `iconRepo.getAllIconDatas` during `execute`, and the builders read with `getById`. Any read on `_db` inside the operation deadlocks.

**The notifier.** `_serial` wraps the operation in the unit of work, inside the queue:

```dart
final result = _tail.then(
  (_) => runZoned(() => _uow.run(op), zoneValues: {#undoRedoLock: true}),
);
```

- The transaction boundary is a whole operation: the `run` builder plus its execute, one `undo` or `redo`, and all N steps of a `jumpTo`. The existing in-memory stack rollback in `jumpTo` and `undo`/`redo` now matches the database rollback.
- `refreshAll()` and the other reloads after an operation run after commit, outside the transaction. `run` resolves only after `_uow.run` has committed.
- Failure keeps the 0008 policy: the error goes to the caller of that operation, and operations queued after it still run.

**Wiring.** `sqliteSessionProvider` is built from `databaseProvider`. `unitOfWorkProvider` returns that same session, so repos and the notifier share one instance and production needs no extra override. Both live in `repository_providers.dart`. `undoRedoProvider` reads `unitOfWorkProvider` in `build`.

**Stateful commands.** `DeleteTagCommand` and `UpdateTagCommand` fill fields during `execute` (`_deletedIcon`, `_associatedTaskIds`, `_originalTitles`).
- After a rolled-back execute the command is thrown away.
- After a rolled-back redo it goes back on the redo stack with partly overwritten fields. That is safe because `execute` clears and rebuilds them.
- Rule for future commands: state captured in `execute` must be rebuilt in full on every `execute`.

## Risks

- **A repo method still uses `_db` inside an operation and deadlocks the app.** It hangs with no error, with only sqflite's "database has been locked" warning after 10s.
- **A fire-and-forget DB call inside an operation** runs after commit, in the transaction's zone, and hits a closed `txn`. All current code awaits its writes.
- **A future command calls a repo that is not migrated** (history, settings) inside an operation and deadlocks.
- **Behaviour change:** UI reads now wait for a running command instead of seeing partial state. With local SQLite this takes milliseconds.
- **Test wiring.** Containers that read `undoRedoProvider` without overriding `databaseProvider` throw once the notifier depends on `unitOfWorkProvider`.

## Plan

One PR. Write the failing tests of each step first.

1. **Contract and session.** Add `lib/core/undo_redo/unit_of_work.dart` (`IUnitOfWork`) and `lib/features/common/data/database/sqlite_session.dart` (`SqliteSession`), with `test/features/common/data/database/sqlite_session_test.dart`.
2. **Repos.** Make `TaskRepository`, `ProjectRepository`, `LabelRepository`, `TagRepository` and `TagIconRepository` take a `SqliteSession`. Replace every `_db`/`db` use with `session.executor` and every `_db.transaction` with `session.run`. Pass `session.executor` to `loadTasksWithRelations` and the relation writers. Update `repository_providers.dart` (`sqliteSessionProvider`, `unitOfWorkProvider`) and the constructors in the matching repo tests. After this, no migrated repo file may contain `Database` except in the session.
3. **Notifier.** Inject `IUnitOfWork` into `UndoRedoNotifier` and wrap `_serial` as in Design. Add a pass-through `FakeUnitOfWork` (it counts its runs) to `test/helpers/` and an override for it to `TestTaskRepositories.providerOverrides`. Add the same override to any other container the suite shows reading `undoRedoProvider`.
4. **Integration test.** Add `test/core/undo_redo/transactional_commands_test.dart` against a real in-memory DB with real repos.
5. **Roadmap.** Tick Transactional Commands in `ROADMAP.md`.

## Verification

- **`SqliteSession`** (in-memory ffi DB):
  - A throw inside `run` rolls back every write in it and rethrows.
  - A nested `run` joins the outer one: a write made in it is gone after the outer one throws, and only one transaction is opened.
  - `executor` is the transaction inside `run` and the database outside it.
  - Two sessions on two databases don't share an ambient transaction.
- **Deadlock guard**, one test per migrated repo: every public method, reads included, called inside `session.run` completes within a short `timeout`. This catches a leftover `_db` use.
- **Notifier**, with `FakeUnitOfWork`:
  - `execute`, `run`, `undo` and `redo` each call `run` once.
  - A `jumpTo` across 3 steps calls `run` once.
  - The existing tests in `undo_redo_test.dart` pass unchanged.
- **Integration**, with the real DB and real repos:
  - A `CompoundCommand` whose third child throws leaves every table unchanged, leaves both stacks unchanged, and gives the error to the caller.
  - The same holds for a failing `undo`, a failing `redo`, and a `jumpTo` that fails on its second step.
  - A `run` builder's read and the command's write happen in one transaction: the write is rolled back together with anything the builder wrote.
  - `DeleteTagCommand` with a task update that throws leaves the tag, its icon and every task title unchanged.
  - The operation queued after a rolled-back one still runs and commits, and `isProcessing` ends false.
- **Fire-and-forget and unmigrated repos:** caught by review and by the deadlock guard. There is no automated check.
- `flutter analyze` is clean. `dart format .` is applied. The full `flutter test` suite passes, which covers the test-wiring risk.
- **Manual:**
  - Delete a tag used by several tasks, then undo. The tag, its icon and the titles all come back.
  - Hold Ctrl+Z and Ctrl+Y through a mixed history. The UI never freezes.

## Assumptions

- SQLite operations are fast enough that holding the write lock for a whole operation, builder reads included, is never noticeable.
- `refreshAll` keeps running outside the queue. It waits for the lock but takes no part in the transaction.
