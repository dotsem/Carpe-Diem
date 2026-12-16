# Quality audit — 2026-12-14

**Scope:** whole repo, read-only. Assumed load: one user, one desktop, one local SQLite database.

**Revision:** [`b03fee4899e7e91e994bb667c15832ca075a7c26`](https://github.com/dotsem/Carpe-Diem/tree/b03fee4899e7e91e994bb667c15832ca075a7c26), the commit checked out when this audit file was created.

**What this repo does:** a local-first Flutter desktop planner. Tasks, projects, labels and tags live in SQLite, with undo/redo, a 7-day planning window, kanban/list views and Markdown import.

## Verdict

Multi-step database writes are transactional, and the reorder engine has tests for boundary cases. The most serious finding is that undoing a delete can silently lose task and label assignments. In the UI, duplicated callbacks and repeated work during rebuilds are the main maintenance and performance concerns.

**Strong:**
- Data layer: every multi-step write runs in a transaction (`SqliteSession`), queries take parameters, foreign keys are on, migrations are versioned, and a test covers upgrading an old database.
- Structure: clean feature folders (data / domain / presentation), logic in services with no UI code, pure reorder logic.
- Tests: about 22.7k test lines against 31k lines in `lib/`, with edge cases for the reorder engine (urgent and overdue boundaries, moving subtasks). The trickiest code is the best tested.
- Discipline: `shortcut:` markers, `CLAUDE.md` rules mostly followed, almost no generated bloat.

**Weak:**
- Undo restores the deleted row but not the rows the database changed during the delete (#1). The tests use mocked repositories, so they can't see this.
- UI widgets are bloated: `TaskListView` takes 22 parameters, handlers are copy-pasted between screens, and three files exceed the 300-line rule.
- Small slips at the edges: the Markdown import drops the completion date and mishandles `[X]`.

## scc metrics

- **DRYness 0.48** (`scc -a lib`): normal for Flutter, where many lines are just closing brackets. Not a sign of copy-paste.
- **Hotspots** (`scc --hotspots`, complexity × change frequency): `task_list_view.dart`, `backlog_screen.dart`, `project_grid.dart`, `task_bulk_actions.dart`. The UI layer churns most.
- `task_reorder_engine.dart` (complexity 110) and `lexorank.dart` (77) are the most complex files, but they are stable and covered by 14 test files. No bug found in `lexorank.dart`.

## Must fix

### 1. Undoing a delete leaves the data broken

GitHub issue [#193](https://github.com/dotsem/Carpe-Diem/issues/193)

`lib/core/undo_redo/command.dart:52-69`, `lib/features/projects/presentation/providers/project_provider.dart:127`, `lib/features/labels/presentation/providers/label_provider.dart:89`

- **What this is:** `DeleteCommand.undo` re-inserts the deleted row.
- **Problem:** the database's foreign keys also change other rows during a delete, and undo doesn't restore them:
  - Deleting a project sets `tasks.projectId` to NULL (`ON DELETE SET NULL`). Undo brings the project back with no tasks.
  - Deleting a label removes its `task_labels` and `project_labels` links (`CASCADE`). Undo brings the label back with no links.
  - Deleting a blocker task clears `blockedById` on the tasks it blocked.
- **Fix:** follow `TaskCrudService.buildDeleteCommand`: load the affected rows first and put an `UpdateCommand` for each (`projectId: null`, label removed) into a `CompoundCommand`. Compound undo already runs in reverse, so everything is restored. Add one test against an in-memory database: delete a project, undo, and assert its tasks still have the project.
- **If we skip it:** undo looks like it worked, but project and label assignments are silently lost.
- **Why the tests miss it:** `project_provider_test.dart` mocks `delete`, so the foreign-key side effects never run.

### 2. Imported done tasks have no completion date

GitHub issue [#194](https://github.com/dotsem/Carpe-Diem/issues/194)

`lib/features/tasks/domain/services/task_markdown_parser.dart:24-30`

- **What this is:** `- [x] foo` is imported with status done.
- **Problem:** `completedAt` is never set. History filters on `completedAt` (`history_repository.dart:25`), and `cleanupHistory` uses `completedAt < threshold`, so these tasks never appear in history and are never cleaned up.
- **Fix:** add `completedAt: isDone ? DateTime.now() : null`, plus one assert in the existing parser test.
- **If we skip it:** every imported done task stays in the backlog forever and never counts in statistics.

## Should fix

### 3. `- [X] foo` imports as a task titled "[X] foo"

GitHub issue [#195](https://github.com/dotsem/Carpe-Diem/issues/195)

`task_markdown_parser.dart:17`

- **Problem:** the regex `[x\s]` only accepts a lowercase x. Because the checkbox group is optional, the whole line still matches and `[X]` ends up in the title. GitHub-style Markdown and Obsidian write `[X]`.
- **Fix:** use `[xX\s]` and compare with `.toLowerCase() == 'x'`. Add one test case.

### 4. The database version and the migration list can disagree

GitHub issue [#196](https://github.com/dotsem/Carpe-Diem/issues/196)

`lib/features/common/data/database/constants/db_constants.dart:2`

- **Problem:** `dbVersion = 8` is typed by hand, separately from each migration's own `version`. If you add migration 9 without bumping the constant, it is silently skipped everywhere. The upgrade test compares against the same constant, so it still passes.
- **Fix:** use `version: allMigrations.last.version` in `database_helper.dart:48` (the list is already ordered) and delete `DbConstants`.

### 5. Three files break the 300-line rule in `CLAUDE.md`

GitHub issue [#197](https://github.com/dotsem/Carpe-Diem/issues/197)

`shortcut_intents.dart` (419), `app_shortcuts.dart` (324), `project_detail_screen.dart` (305)

- **Problem:** `shortcut_intents.dart` does two jobs: it defines 26 intent classes and holds the shortcut help text. The help text hard-codes keys such as `'Ctrl + K'` apart from where the keys are bound, so the two can drift.
- **Fix:** move the `ShortcutEntry` lists to `shortcut_help_entries.dart`. Per `CLAUDE.md`, a split needs the developer's approval.

### 6. The same callback is copied in two screens

GitHub issue [#198](https://github.com/dotsem/Carpe-Diem/issues/198)

`backlog_screen.dart:240-251`, `project_detail_screen.dart:152-160`

- **Problem:** both have the same handler that stores the list order and syncs the search highlight. Both files are top-10 hotspots, so one copy will get a fix the other misses.
- **Fix:** share one implementation, for example in `SearchNavigationUtils` or a mixin on the screen state.

### 7. `TaskListView` does the same work twice on every rebuild

GitHub issue [#199](https://github.com/dotsem/Carpe-Diem/issues/199)

`lib/features/tasks/presentation/widgets/task_list/task_list_view.dart:139-242`

- **Problem:** it watches the whole `taskProvider`, so it rebuilds on any task change. Each rebuild sorts all tasks and builds the task tree twice: once for the focus order (line 156) and again for drawing (lines 205 and 242). Focus nodes are never removed when a task disappears.
- **Fix:** build the tree once into a local variable and use it for both. This deletes code.
- **If we skip it:** fine at a few hundred tasks; with a big backlog, search typing starts to lag.

## Nice to have

### 8. The `isCompleted` column is written but never read

GitHub issue [#200](https://github.com/dotsem/Carpe-Diem/issues/200)

`lib/features/tasks/data/models/task.dart:62`: `status` is the real source of truth. Stop writing the column; dropping it would need a migration and isn't worth one.

**Lean:** about 20–40 fewer lines possible (#4, #6, #7, #8), and no dependencies to remove.

## Not checked

- `flutter analyze` and `flutter test` were not run (the audit was read-only).
- Not read line by line: `task_reorder_engine.dart`, `backlog_screen.dart`, `project_grid.dart`, history/insights SQL, filter modes, the command palette, `packages/dotmaterial`, and the platform runners.
- Test quality was not judged beyond noting that 68 of the 177 test files use mocktail, which is how #1 went unnoticed.
