---
status: done
pr: [180]
depends: []
supersedes: []
superseded_by: []
---

# 0010: Task form values

## Why

- **The form state is ten loose fields.** `_TaskFormPanelState` holds the scheduled date, deadline, project, blocker, parent, labels, tags and placement as separate fields, with about 12 `setState` sites. The file is 294 of 300 lines, so no feature can be added without a split.
- **`TaskFormSubmitHandler.submit` takes 12 named arguments.** Every new field touches the panel, the handler and the handler's two branches.
- **There is no single value to carry between forms.** Spec 0011 (create more) needs "the fields to keep for the next task". Today that rule would live inside a widget state.

## Scope / Non-goals

In scope:

- A freezed `TaskFormValues` holding the entered fields, with `fromTask`, `toDraft` and `inheritable`.
- `_TaskFormPanelState` keeps one `_v` field instead of the loose ones.
- The `Column` of sections moves out of the panel into its own widget, so the panel drops well under 300 lines.
- `TaskFormSubmitHandler.submit` takes `values` instead of the individual fields.
- No behavior change.

Non-goals:

- **The create-more feature.** That is 0011. `inheritable` ships here with its tests but has no caller yet.
- **Moving the form into Riverpod.** The state stays in the State class.
- **Changing `AddTaskPanel`, `EditTaskPanel`, `RightSidebarPanelBody` or the `TaskFormPanel` constructor.** About 14 call sites build `AddTaskPanel`.
- **Changing `TaskDraft` or `addTask`.** `TaskDraft` stays the domain input of the create command.
- **Touching the sections' internals.** Only how they receive values changes.

## Design

- **Two classes with different jobs.**
  - `TaskFormValues` (presentation) is what the form has entered so far.
  - `TaskDraft` (domain) is the input of `addTask`, including title and description.
  - `values.toDraft(title, description)` bridges them.
- **Fields of `TaskFormValues`:** `scheduledDate`, `deadline`, `projectId`, `blockedById`, `parentId`, `labelIds`, `tagIds`, `placement`. All nullable or empty by default, except `placement`.
- **Title and description are not in it.** Their controllers own the text. Mirroring it would give two sources of truth.
- **`placement` is nullable.** `null` means "unchanged" when editing. Creating maps `null` to `TaskPlacement.bottom` in `toDraft`. This is why `TaskDraft` is not reused: its placement is non-null.
- **Not in the object:** `_projectTasks` and `_inheritedLabelIds` (loaded, not entered), `_titleError`, the menu controllers and `_previousParsedIds` (UI state).
- **`fromTask(Task)`:** copies the fields. `placement` is `urgent` when `task.isUrgent`, otherwise `null`. This keeps the existing edit semantics: `isUrgent` is derived from `placement == urgent` at submit.
- **`inheritable()`:** keeps `projectId`, `parentId`, `labelIds` and `scheduledDate`. Everything else resets to the defaults of a new form (`placement` to `bottom`, no deadline, no blocker, no tags).
- **Sections.** They receive the needed values and one `onChanged(TaskFormValues)` callback. The existing section widgets keep their own props. The extracted fields widget adapts them, so the sections are not rewritten.
- **Rejected:** a Riverpod notifier for the form. It would move the async project loading and the title-to-tag sync listener, and rewrite every section, for no feature that needs it.

## Risks

- **`isUrgent` and `placement` drift.** Edit mode derives urgency from the placement at submit. A wrong `fromTask` mapping silently changes urgency or placement on save.
- **Tag sync.** `TagSyncUtils.syncTitleToPicker` reads and writes the selected tag ids from the title listener. A stale `_v` captured in the listener would drop tag changes.
- **Project loading.** `_loadProjectDetails` writes project, scheduled date and deadline after an `await`. If it writes a whole stale `_v` it will overwrite edits made in the meantime.
- **Submit regressions.** The handler has a tag-prompt branch (cancel, create, strip) and separate create and edit branches. The existing handler tests cover them.

## Plan

Commits are made by the developer. Each step leaves `flutter analyze` and the affected tests green.

1. **Tests first for the value type.** Add `test/features/tasks/presentation/widgets/form/task_form_values_test.dart` covering `fromTask` (urgent and non-urgent), `toDraft` (placement default, trimmed values passed through) and `inheritable` (kept versus reset fields). Run it and confirm it fails because the type does not exist.
2. **Add the type.** `lib/features/tasks/presentation/widgets/form/task_form_values.dart` (freezed), then `dart run build_runner build -d`. The step 1 tests pass.
3. **Submit handler.** Change `TaskFormSubmitHandler.submit` to take `values`. Update `task_form_submit_handler_test.dart` and `..._clear_test.dart` call sites only, without loosening any assertion.
4. **Panel.** Replace the loose fields with `_v`. Writes go through `_v = _v.copyWith(...)` inside `setState`. `_loadProjectDetails` and the tag listener copy from the current `_v` at write time, not from a captured value.
5. **Split.** Extract the section `Column` into `form/task_form_fields.dart` (a `StatelessWidget`). `task_form_panel.dart` keeps lifecycle, loading and submit.
6. **Verify.** `dart format .`, `flutter analyze`, then the tests under `test/features/tasks/presentation/widgets/form/`.

## Verification

- **`isUrgent` and `placement` drift:** `fromTask` tests for both urgency values, plus an existing or new panel test that editing an urgent task and saving keeps it urgent.
- **Tag sync:** an existing or new panel test that typing a known `#tag` in the title selects it, and deselecting removes it.
- **Project loading:** a panel test where the project is changed and a deadline is set before the load resolves. Both survive.
- **Submit regressions:** the existing handler tests, unchanged in what they assert.
- **No behavior change:** manual pass through create, edit, add subtask and the tag prompt.

## Assumptions

- The split target (`task_form_fields.dart`) was approved in conversation as part of this refactor. It is the only split.
- The panel's `initial*` constructor args stay. The panel builds its first `TaskFormValues` from them.
