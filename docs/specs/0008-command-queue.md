---
status: done
pr: [166]
depends: []
supersedes: []
superseded_by: []
---

# 0008: Command queue

## Why

- **Commands are dropped silently.** `UndoRedoNotifier.execute`, `undo`, `redo` and `jumpTo` start with `if (state.isProcessing) return;`. The caller gets a normal `Future<void>` back and can't tell that nothing ran. `TaskNotifier.addTask` then calls `refreshAll()` as if the task exists. A double-clicked checkbox, fast task entry or a held Ctrl+Z loses input.
- **Commands are built outside any lock.** Almost every call site reads the repo before it builds a command:
  - `updateTask`, `updateTaskStatus`, `updateProject`, `updateLabel` and `updateTag` read `previous` with `repo.getById`.
  - `addTask` computes `sortOrder` from `getRelevantTasksList`.
  - `deleteTask` collects subtasks, and `bulkReorderTasks` reads the current rows.

  If action B is built while action A is still executing, B's snapshot is from before A. Queuing only the execute step would make this worse, because B would then run for sure:
  - B's `next` overwrites A's change to the same entity.
  - Undoing B restores B's `previous`, which is the state before A. A is gone from the database but still on the undo stack.
  - Two quick "add at top" actions compute the same `sortOrder`.
- **Undo has to wait its turn too.** Ctrl+Z during a slow create must undo that create, not the command that was on top before it started.
- **MCP (v0.9.0) depends on this.** Agent calls will arrive alongside user input. Dropping them silently is not acceptable.

## Scope / Non-goals

In scope:

- One serial queue in `UndoRedoNotifier` that every operation goes through: execute, undo, redo and jumpTo.
- A `run` entry point that builds and executes a command inside the queue.
- Moving every call site that reads the repo to build its command over to `run`.

Non-goals:

- **Database transactions.** Tracked separately as Transactional Commands. This spec leaves one `_serial` method where `db.transaction` can wrap the operation later.
- **Commands built from a widget's in-memory entity** (`startTask(task)`, `deleteProject(project)`, `reorderTask`). These were already as stale as the widget before this spec. They stay on `execute` and are not changed.
- **A queue limit or merging of key repeats.** SQLite is local, each operation takes milliseconds, and the queue rarely holds more than 1–2 items.
- **Removing the `isProcessing` gate in the undo panel** ([undo_redo_panel.dart](../../lib/features/common/presentation/shell/undo_redo_panel.dart)). It still works and is harmless.
- **`autoScheduleDeadlines`.** It bypasses undo on purpose ([0005](0005-refresh-and-async-correctness.md)).

## Design

**The queue.** A future chain, with no package and no explicit queue data structure:

```dart
Future<void> _tail = Future.value();

Future<T> _serial<T>(Future<T> Function() op) {
  assert(Zone.current[#undoRedoLock] != true, 'nested undo/redo op deadlocks');
  final result = _tail.then(
    (_) => runZoned(op, zoneValues: {#undoRedoLock: true}),
  );
  // why: one failed op must not poison every op queued after it
  _tail = result.then((_) {}, onError: (_) {});
  return result;
}
```

- `execute`, `undo`, `redo` and `jumpTo` each wrap their current body in `_serial`. The `if (state.isProcessing) return;` guards are deleted.
- `isProcessing` keeps its meaning ("an operation is running right now"). Each operation still sets it to true at the start and false at the end, so the true→false listeners in the task, project and label providers and in `ActionToastHandler` fire once per operation, the same as today.
- Emptiness checks move inside the operation. `undo` checks `_undoStack.isEmpty` when it runs, not when it is queued. Two queued undos with one command on the stack give one undo and one no-op.
- `jumpTo(target)` already does nothing when `target` is in neither stack. That covers a target removed by an operation queued earlier.

**The entry point:**

```dart
/// Builds a command and executes it, in order with every other undo/redo
/// operation. A null command is skipped. Errors from [build] or execute
/// complete the returned future and leave the stacks unchanged.
Future<void> run(Future<Command?> Function() build) => _serial(() async {
  final cmd = await build();
  if (cmd != null) await _executeNow(cmd);
});

Future<void> execute(Command cmd) => _serial(() => _executeNow(cmd));
```

`_executeNow` is today's `execute` body without the guard. `isProcessing` goes to true when the operation starts, before `build` runs, so the build counts as part of the operation.

**Re-entrancy.** A builder must not call `execute`, `run`, `undo`, `redo` or `jumpTo`. Doing so would wait for its own operation to finish and hang forever. The zone assert catches this in debug builds and tests. `_promptParent` runs after `executeCommand` returns, outside the builder, so it is safe.

**Failure policy.** A failed operation rethrows to its own caller only. Operations queued after it still run. Each one builds from the database as it is at that moment, so none of them depends on the failed one.

**Call sites.** `TaskNotifier` gains one wrapper next to `executeCommand`:

```dart
Future<void> runCommand(Future<Command?> Function() build) async {
  await ref.read(undoRedoProvider.notifier).run(build);
  await refreshAll();
}
```

Each call site that reads the repo moves its reads and build into the closure:

```dart
// before
final oldTask = await repo.getById(task.id);
if (oldTask == null) return;
final cmd = await crudService.buildUpdateWithPropagationCommand(...);
await executeCommand(cmd);

// after
await runCommand(() async {
  final oldTask = await repo.getById(task.id);
  if (oldTask == null) return null;
  return crudService.buildUpdateWithPropagationCommand(...);
});
```

| File | Methods |
| --- | --- |
| `task_provider.dart` | `addTask`, `updateTask`, `deleteTask`, `bulkReorderTasks` |
| `actions/task_completion_actions.dart` | `updateTaskStatus` |
| `actions/task_bulk_actions.dart` | `bulkUpdateTasks`, `bulkDeleteTasks`, `importTasksFromMarkdown` |
| `actions/task_hierarchy_actions.dart` | `reparentTasks`, `createParentWithSubtasks` |
| `actions/task_schedule_actions.dart` | `unScheduleTask`, `scheduleTaskWithCascade`, `scheduleTasksForDate` |
| `project_provider.dart` | `reorderProject`, `updateProject` |
| `label_provider.dart` | `updateLabel`, `deleteLabel` |
| `tag_provider.dart` | `updateTag`, `deleteTag` |

These stay on `execute`, because they build only from their arguments or in-memory state: `rescheduleOverdue`, `populateProfile`, and every create and delete not listed above.

The project, label and tag providers have no `runCommand` wrapper. They call `ref.read(undoRedoProvider.notifier).run(...)` directly and keep their existing reloads after it.

Optimistic state updates (`reorderTask`, `bulkReorderTasks`, `reorderProject`) stay outside the closure, so the UI still updates at once.

## Risks

- **A builder calls back into undo/redo and hangs.** It hangs forever in release builds, where the assert is stripped. The assert plus the call-site tests are the guard. Keep builders limited to repo reads and command construction.
- **Toast spam.** Ten queued commands give ten toasts. If `ToastUtils.showUndoable` stacks toasts instead of replacing them, this is noisy. Check during manual verification.
- **Held Ctrl+Z now replays every key repeat.** Previously most repeats were dropped. This is the correct behaviour, but it feels different.
- **Refresh order.** `refreshAll()` runs after the caller's own operation, not after the queue is empty. A refresh can show the state between two queued commands. The next refresh corrects it, which is the same as today's behaviour between separate actions.

## Plan

One PR.

1. **Notifier.** Write the failing tests first (Verification). Then add `_serial`, `run`, `_executeNow`, wrap `undo`/`redo`/`jumpTo`, and delete the guards. Replace the test `should ignore commands when isProcessing is true` with the queuing tests.
2. **Tasks.** Add `runCommand` and migrate the task call sites in the table.
3. **Projects, labels and tags.** Migrate their call sites.
4. **Roadmap.** Tick Command Queue in `ROADMAP.md`.

## Verification

- **Notifier tests** in `test/core/undo_redo/undo_redo_test.dart`, using commands whose futures a `Completer` controls:
  - An execute started while another is running runs after it. Both end up on the undo stack in call order.
  - An undo queued behind an execute undoes that execute.
  - `run` calls its builder only after the previous operation has finished. The builder sees the database state that operation left.
  - A builder returning null leaves the stacks unchanged and resolves normally.
  - A failing operation rethrows to its own caller. The next queued operation still runs, and `isProcessing` ends up false.
  - Two undos queued with one command on the stack give one undo and one no-op.
  - `isProcessing` goes true→false once per operation (a listener counts the transitions).
  - Calling `execute` from inside a `run` builder throws the assertion error.
- **Regression test for the stale snapshot**, in `test/features/tasks/presentation/providers/task_undo_redo_integration_test.dart`, using `TestTaskRepositories`. Stub `mockTaskRepo.getById` and `update` against a shared `Map<String, Task>`, so a read sees the writes made before it. The test: start two `updateTask` calls on the same task without awaiting in between. Both must apply, and one undo must restore the state after the first update, not the original.
- `flutter analyze` is clean. Existing `undo_redo_test`, `undo_redo_shortcuts_test` and the task provider tests pass.
- **Manual:**
  - Double-click a task checkbox: it ends up back where it started, and two entries appear in the undo panel.
  - Hold Ctrl+Z: every step undoes in order.
  - Add tasks quickly at the top: no duplicate sort order.
