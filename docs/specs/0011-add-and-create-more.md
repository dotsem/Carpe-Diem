# 0011: Add and create more

Status: draft

Depends on 0010 (`TaskFormValues`).

## Why

- **Entering several related tasks means reopening the form each time.** After a submit the sidebar closes. To add the next task in the same project (or under the same parent, with the same labels or day) you open a new form and set those fields again.
- **ROADMAP v0.9.0:** "Add & Create More: Easily create more tasks with the same metadata."

## Scope / Non-goals

In scope:

- A shortcut, `Ctrl+Shift+Enter` (`Cmd` on macOS), in the create form. It saves the task and resets the form in place for the next one.
- The next form keeps what groups tasks: project, parent, labels and scheduled date.
- A help row for the shortcut.

Non-goals:

- **A persistent "keep open" mode or footer toggle.** The shortcut is one-shot.
- **A new confirmation.** The existing undoable toast already shows after each created task.
- **Create-more from the edit form.** The shortcut does nothing when editing.
- **Changing `AddTaskPanel`, the sidebar notifier or the panel key.**
- **The shortcut system rewrite.** Spec 0007 (draft) will migrate the form shortcuts. This adds one entry the same way the others work today.

## Design

- **Reset in place, not close and reopen.** Two facts in the code make reopening unreliable:
  - `RightSidebarPanelBody` keys the form by its initial args. Submitting with the same inherited args gives the same key, and `close()` followed by `open()` in one synchronous run never renders a frame in between. Flutter reuses the State, so the old title and fields would stay.
  - `RightSidebarNotifier.open` returns early when the new panel equals the active one.

  Resetting inside `_TaskFormPanelState` avoids both, and the panel does not flicker.
- **What carries over:** `TaskFormValues.inheritable()` from 0010. Placement resets to bottom, and deadline, blocker and tags reset. Title and description are cleared.
- **Reset only after a successful submit.** `submit` returns `false` when the user cancels the new-tag prompt. Then nothing resets and the form keeps its content.
- **Subtask forms keep the parent.** `parentId` is inherited, so siblings are added under the same parent. The existing "reopen the parent's edit panel" navigation after a subtask submit is skipped in this mode.
- **`submit` gets a `keepOpen` flag** (default `false`). When set, it does not close the sidebar or navigate. It still creates tags and the task exactly as today.
- **Focus.** The title field uses `autofocus: true`, which only fires on first build. The panel owns a `FocusNode` for the title, passed through the basics section, and requests focus after a reset.
- **Shortcut handling.** `Ctrl+Enter` already submits. The key handler checks shift first, so `Ctrl+Shift+Enter` calls the create-more callback and plain `Ctrl+Enter` is unchanged. The callback is `null` when editing, so the key does nothing there.
- **Rejected:** closing and reopening with the inherited args as constructor args (key and equality problems above), and a footer toggle (more UI for a power-user flow).

## Risks

- **Silent no-reset.** A reset that misses a field leaves a stale deadline, blocker or tag on the next task, which is easy to overlook.
- **Optimistic reset.** `addTask` is fire-and-forget (`unawaited`), as today. The form resets before the command finishes. A failed create would be reported only by the existing error handling.
- **Tag prompt interplay.** A title with an unknown `#tag` opens `CreateTagsPromptDialog`. The reset must wait for that dialog's result.
- **Toast position.** The toast appears bottom right, over the sidebar footer, during rapid entry.
- **Key conflict.** `Ctrl+Shift+Enter` may collide with an existing binding.

## Plan

Commits are made by the developer.

1. **Tests first.** Add tests, run them and confirm they fail:
   - In `task_form_shortcuts_test.dart`, `Ctrl+Shift+Enter` calls the create-more callback and not the submit callback. Plain `Ctrl+Enter` still submits. With no callback, the key is not handled.
   - In `task_form_panel_test.dart`, after create-more the title and description are empty, project, parent, labels and scheduled date are kept, and deadline, blocker, tags and placement are reset. A cancelled tag prompt resets nothing.
   - In the handler tests, `keepOpen: true` does not close the sidebar or open the parent panel.
2. **Handler.** Add `keepOpen` to `TaskFormSubmitHandler.submit`.
3. **Shortcut.** In `task_form_shortcuts.dart`, add an optional `onSubmitAndAddMore` and check shift before the plain submit case. Add the help row `Ctrl + Shift + Enter`, "Save and create another", to `taskDialogShortcutEntries` in `shortcut_intents.dart`.
4. **Panel.** In `task_form_panel.dart`, add `_submitAndAddMore`: submit with `keepOpen`, and on `true` set `_v = _v.inheritable()`, clear both controllers, the title error and the tag bookkeeping, then request title focus. Pass `null` when editing. Add the title `FocusNode` (created and disposed in the panel) and thread it through `TaskBasicsSection`.
5. **Verify.** `dart format .`, `flutter analyze`, then the tests under `test/features/tasks/presentation/widgets/form/`.

## Verification

- **Silent no-reset:** the panel test above asserts every field, kept and reset.
- **Optimistic reset:** no new check. The behavior matches today's close-after-submit.
- **Tag prompt:** the panel test with a cancelled prompt.
- **Toast position:** manual. Create three tasks in a row and confirm the toast does not hide the title field or the footer.
- **Key conflict:** grep `Shift` and `enter` bindings in `lib/` and the help overlay. Manual check on Linux and macOS.
- **Subtask flow:** manual. From "add subtask", create two siblings and confirm the parent panel is not reopened between them.

## Assumptions

- The shortcut is not shown as a footer button. The help overlay row is the only discovery path.
- The existing undoable toast for an executed command is shown for `addTask`, as `ActionToastHandler` handles every command. I did not trace the exact toast text.
