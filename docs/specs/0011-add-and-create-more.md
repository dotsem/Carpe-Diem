---
status: done
pr: [181]
depends: [0010]
supersedes: []
superseded_by: []
---

# 0011: Add and create more

Depends on 0010 (done, #180): `TaskFormValues` and `inheritable()`.

## Why

- **Entering several related tasks means reopening the form each time.** After a submit the sidebar closes. To add the next task in the same project (or under the same parent, with the same labels or day) you open a new form and set those fields again.
- **ROADMAP v0.9.0:** "Add & Create More: Easily create more tasks with the same metadata."

## Scope / Non-goals

In scope:

- A "create and add another" action in the create form, reachable two ways:
  - the shortcut `Ctrl+Shift+Enter` (`Cmd` on macOS),
  - a joined button next to "Create Task" in the footer.
- It saves the task and resets the form in place. The next form keeps project, parent, labels and scheduled date.
- A help row for the shortcut.
- `SplitButtonHalf` (in `packages/dotmaterial`) gets optional colors, so the footer's joined button can be the solid primary button.

Non-goals:

- **A persistent "keep open" mode.** The action is one-shot.
- **A new confirmation.** The existing undoable toast already shows after each created task.
- **The toast covering the footer.** The toast is bottom right, like the sidebar footer, and may cover it during rapid entry. This is accepted. `ToastUtils.alignment` does not change.
- **Create-more from the edit form.** The shortcut does nothing and the button is not shown when editing.
- **Changing `AddTaskPanel`, the sidebar notifier or the panel key.**
- **The shortcut system rewrite.** Spec 0007 (draft) will migrate the form shortcuts. This adds one entry the same way the others work today.

## Design

- **Reset in place, not close and reopen.** Two facts in the code make reopening unreliable:
  - `RightSidebarPanelBody` keys the form by its initial args. Submitting with the same inherited args gives the same key, and `close()` followed by `open()` in one synchronous run never renders a frame in between. Flutter reuses the State, so the old title and fields would stay.
  - `RightSidebarNotifier.open` returns early when the new panel equals the active one.

  Resetting inside `_TaskFormPanelState` avoids both, and the panel does not flicker.
- **What carries over:** `TaskFormValues.inheritable()`. Placement resets to bottom, and deadline, blocker and tags reset. Title and description are cleared.
- **Reset order matters.** The title controller's listener (`_onTitleChanged`) runs on every text change, including `clear()`. It syncs tags against `_v.tagIds` and `_previousParsedIds`. The reset therefore resets `_previousParsedIds` and clears the controllers first, then sets `_v` last in a single `setState`. Setting `_v` first lets the listener write stale tag ids back.
- **One submit path.** `_submit` gets an `addMore` flag. It keeps the existing validation (an empty title shows the error and does nothing), calls the handler with `keepOpen: addMore`, and resets only when the handler returns `true`. The shortcut and the button both call `_submit(addMore: true)`.
- **Reset only after a successful submit.** `submit` returns `false` when the user cancels the new-tag prompt. Then nothing resets and the form keeps its content.
- **Subtask forms keep the parent.** `parentId` is inherited, so siblings are added under the same parent. The existing "reopen the parent's edit panel" navigation after a subtask submit is skipped in this mode.
- **`submit` gets a `keepOpen` flag** (default `false`). When set, it does not close the sidebar or navigate. It still creates tags and the task exactly as today.
- **Rapid entry is safe.** `addTask` runs through the serial command queue (spec 0008), so quick successive creates cannot compute the same `sortOrder`.
- **Focus.** The title field uses `autofocus: true`, which only fires on first build. The panel owns a `FocusNode` for the title. `TagAutocompleteTextField` already accepts a `focusNode`, so the tags feature is untouched. The node is passed through `TaskFormFields` and `TaskBasicsSection`, and the panel requests focus after a reset.
- **Shortcut handling.** `Ctrl+Enter` already submits. The key handler checks shift first, so `Ctrl+Shift+Enter` calls the create-more callback and plain `Ctrl+Enter` is unchanged. The callback is `null` when editing, so the key does nothing there.
- **Footer button.** When creating, the footer shows a joined button: the "Create Task" half and an icon-only trailing half (`Icons.playlist_add`) with the tooltip "Create & add another (Ctrl+Shift+Enter)". Both halves are `SplitButtonHalf` in the theme's solid primary colors. When editing, the footer is unchanged.
- **`SplitButtonHalf` colors.** Two optional params, `backgroundColor` and `foregroundColor`. The defaults equal today's values (primary at 30% alpha and the default foreground), so `AddSubtaskButton` renders the same. Both are needed: the default foreground is `primary`, which would be unreadable on a solid primary background. When a custom background is passed, elevation is 0, so the half looks like the flat `FilledButton` it replaces.
- **Rejected:** closing and reopening with the inherited args as constructor args (key and equality problems above), a footer toggle (a mode to remember), a `ButtonStyle` param on `SplitButtonHalf` (callers could override the joined shape it exists to own), and a `filled` flag (fixes one extra look instead of making the color a choice).

## Risks

- **Silent no-reset.** A reset that misses a field leaves a stale deadline, blocker or tag on the next task, which is easy to overlook.
- **Tag listener interplay.** Clearing the title fires `_onTitleChanged`. A wrong reset order restores stale tags.
- **Optimistic reset.** `addTask` is fire-and-forget (`unawaited`), as today. The form resets before the command finishes. A failed create would be reported only by the existing error handling.
- **Tag prompt interplay.** A title with an unknown `#tag` opens `CreateTagsPromptDialog`. The reset must wait for that dialog's result.
- **Package default drift.** Changing `SplitButtonHalf` could alter `AddSubtaskButton`.
- **Key conflict.** `Ctrl+Shift+Enter` may collide with an existing binding.

## Plan

Commits are made by the developer.

1. **Tests first.** Add tests, run them and confirm they fail:
   - In `packages/dotmaterial/test/split_button_half_test.dart`, custom `backgroundColor` and `foregroundColor` are applied (and elevation is 0), and with none passed the defaults are unchanged.
   - In `task_form_shortcuts_test.dart`, `Ctrl+Shift+Enter` calls the create-more callback and not the submit callback. Plain `Ctrl+Enter` still submits. With no callback, the key is not handled.
   - In `task_form_panel_test.dart`:
     - After create-more the title and description are empty, project, parent, labels and scheduled date are kept, and deadline, blocker, tags and placement are reset.
     - A title with a known `#tag` does not leave a tag selected in the next form.
     - An empty title shows the error and resets nothing.
     - A cancelled tag prompt resets nothing.
     - The footer button appears when creating and not when editing, and tapping it creates and resets.
   - In the handler tests, `keepOpen: true` does not close the sidebar or open the parent panel.
2. **`SplitButtonHalf`.** Add the two optional color params in `packages/dotmaterial/lib/split_button_half.dart`.
3. **Handler.** Add `keepOpen` to `TaskFormSubmitHandler.submit`.
4. **Shortcut.** In `task_form_shortcuts.dart`, add an optional `onSubmitAndAddMore` and check shift before the plain submit case. Add the help row `Ctrl + Shift + Enter`, "Save and create another", to `taskDialogShortcutEntries` in `shortcut_intents.dart`.
5. **Footer.** In `sections/task_form_footer.dart`, add an optional `onSubmitAndAddMore`. When it is non-null (create mode), render the joined button; otherwise the existing `FilledButton`.
6. **Panel.** In `task_form_panel.dart`:
   - Give `_submit` the `addMore` flag, and on success reset in the order from Design.
   - Pass `onSubmitAndAddMore` to the footer and the shortcuts, `null` when editing.
   - Add the title `FocusNode` (created and disposed in the panel) and thread it through `TaskFormFields` and `TaskBasicsSection`.
7. **Verify.** `dart format .`, `flutter analyze`, then the tests under `test/features/tasks/presentation/widgets/form/` and `packages/dotmaterial`.

## Verification

- **Silent no-reset:** the panel test above asserts every field, kept and reset.
- **Tag listener interplay:** the panel test with a known `#tag` in the title.
- **Optimistic reset:** no new check. The behavior matches today's close-after-submit.
- **Tag prompt:** the panel test with a cancelled prompt.
- **Package default drift:** the dotmaterial test for unchanged defaults, and the existing `AddSubtaskButton` tests.
- **Key conflict:** grep `Shift` and `enter` bindings in `lib/` and the help overlay. Manual check on Linux and macOS.
- **Subtask flow:** manual. From "add subtask", create two siblings and confirm the parent panel is not reopened between them.
- **Button look:** manual. The joined button looks like the old solid "Create Task" in light and dark themes.

## Assumptions

- The trailing half is icon-only with a tooltip, as in `AddSubtaskButton`. It carries no shortcut badge.
- Elevation is 0 only when a custom background color is passed.
- The existing undoable toast for an executed command is shown for `addTask`, as `ActionToastHandler` handles every command. I did not trace the exact toast text.
