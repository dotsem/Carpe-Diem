---
status: approved
pr: []
depends: []
supersedes: []
superseded_by: []
---

# 0013: Date picker keyboard navigation

## Why

- Arrow keys only move Flutter's focus highlight in `CalendarDatePicker`, so a date needs a second key press before it is selected. Result: slow keyboard flow.
- Plain Enter selects but does not close the dialog (only Ctrl+Enter confirms via `SizedDialog`). Result: inconsistent confirm behaviour.
- `RangeDatePicker` has no keyboard support at all. Result: the history date range is mouse-only.
- `CalendarDatePicker` cannot be moved programmatically. Result: it can't be fixed by wrapping it.

## Scope

In:

- Replace `CalendarDatePicker` in `CustomDatePickerDialog` with a custom grid.
- Add keyboard navigation to `RangeDatePicker` (`PickDateRangeDialog`).
- Share one pure cursor-movement function and one grid between both pickers.
- Arrows and h/j/k/l move the cursor (key map injected by the app).
- Enter and Ctrl/Cmd+Enter confirm; a mouse click confirms the single picker.

Out:

- Year picker and text-entry mode of `CalendarDatePicker` (dropped).
- Typed date field.
- Changes to `DatePickerButton`, the context-menu caller, or `SizedDialog`.
- Reusing `ProjectGrid.moveFocus` / `FocusUtils.pickNeighbour`.
- Touch-specific behaviour (see Design).

## Design

### Own grid instead of wrapping `CalendarDatePicker`

`CalendarDatePicker` reads `initialDate` once and exposes no way to move its selection or month. Keyboard behaviour is therefore built on a new `DayGrid` widget in `packages/dotmaterial/lib/src/`, extracted from the grid rendering already in `range_date_picker.dart`. The grid is stateless apart from a focused cursor date handed in by its parent.

Rejected: wrapping `CalendarDatePicker` and rebuilding it with a new `Key` per key press (resets month view and focus).

### Pure cursor movement

`DateTime moveCursor(DateTime cursor, LogicalKeyboardKey key, DateTime first, DateTime last)` is a pure function: left/right ±1 day, up/down ±7 days, PageUp/PageDown ±1 month (day clamped to month length), Home/End to first/last day of the month. The result is clamped to `[first, last]`. The view month always follows the cursor. Dates are date-only (no time component).

### Key map injected, wired through `Shortcuts`/`Actions`

`DayGrid` owns its `Focus` and maps keys via `Shortcuts`/`Actions`, not a hardware handler. The key map is an optional `Map<LogicalKeyboardKey, (int dx, int dy)>` parameter, default arrows only, because `dotmaterial` cannot import the app's `shortcut_keys.dart`. The app defines one `datePickerKeyMap` (arrows plus h/j/k/l, built from `LeftKeys`, `DownKeys`, `UpKeys`, `RightKeys`) and passes it from `CustomDatePickerDialog` and the range caller; `RangeDatePicker` and `PickDateRangeDialog` forward the parameter. The map is translated to `moveCursor` by `(dx, dy)`: ±1 per dx, ±7 per dy.

Rejected: hardcoding hjkl in the package (drifts from the app's constants); hoisting the key constants into `dotmaterial` (touches many files for little gain).

### Not reusing the project grid's mover

`ProjectGrid.moveFocus` and `FocusUtils.pickNeighbour` move focus geometrically between existing widgets. That is wrong at month edges (target cell not rendered) and does not clamp to `[first, last]`. Dates use the pure `moveCursor` instead. Only the `(dx, dy)` vocabulary is shared in spirit.

### Key semantics

- Single picker: arrows move the selection directly; Enter and Ctrl/Cmd+Enter confirm and close; Esc cancels (dialog default); a click selects and confirms.
- Range picker: arrows move the cursor; Enter sets the start on the first press and the end on the second (swapped if reversed, as clicks do today) and confirms; Ctrl/Cmd+Enter confirms the current range if both ends are set; a click behaves like Enter at that date.
- The grid autofocuses so keys work as soon as the dialog opens.
- OK and Cancel buttons stay visible.

### Click confirms

Chosen over select-then-OK for speed. Known cost: a mis-tap on touch closes the dialog on the wrong date; the caller can reopen it. Rejected: confirm-on-click for mouse only (extra branch, not requested).

## Risks

- R1: Enter handled twice (grid and `SizedDialog` hardware shortcut) pops the dialog twice.
- R2: Cursor movement is wrong at month/year boundaries or at the first/last date limits.
- R3: Range picker regresses (`range_date_picker_test.dart`, `PickDateRangeDialog` callers) when its grid is extracted.
- R4: Screen-reader semantics of the day cells are lost with `CalendarDatePicker`.
- R5: h/j/k/l are plain characters: if a text field joins a picker dialog, they would be swallowed or misfire.

## Plan

1. test(dotmaterial): failing tests for `moveCursor` (`packages/dotmaterial/test/move_cursor_test.dart`)
2. feat(dotmaterial): `moveCursor` pure function (`packages/dotmaterial/lib/src/move_cursor.dart`)
3. refactor(dotmaterial): extract `DayGrid` with injectable key map from the range picker, keeping its tests green (`lib/src/day_grid.dart`, `lib/src/range_date_picker.dart`)
4. test(dotmaterial): failing widget tests for range picker arrows, Enter, Ctrl+Enter, click
5. feat(dotmaterial): keyboard handling and autofocus in `RangeDatePicker`, `PickDateRangeDialog` confirms (`lib/dialogs/pick_date_range_dialog.dart`)
6. test(common): failing widget tests for single picker (`test/features/common/presentation/widgets/dialogs/custom_date_picker_dialog_test.dart`)
7. feat(common): `datePickerKeyMap`; `CustomDatePickerDialog` and `date_range_button.dart` pass it; `Semantics` on cells (`lib/features/common/presentation/widgets/dialogs/custom_date_picker_dialog.dart`, `lib/features/history/presentation/widgets/date_range_button.dart`)
8. docs: add the new keys to the shortcuts help overlay if date pickers are listed there

## Verification

- R1: widget test: Enter pops exactly once; Ctrl+Enter pops exactly once; h/j/k/l move like arrows when the map is injected.
- R2: unit tests on `moveCursor`: month/year rollover, leap day, clamping at both limits.
- R3: existing `range_date_picker_test.dart` passes unchanged after step 3.
- R4: `Semantics` label (date) and selected flag on each cell, asserted in a widget test.
- R5: accepted, neither dialog has a text field today; add a typing guard like `NonTypingAction` if one is added.

## Assumptions

- `RangeDatePicker` and `PickDateRangeDialog` stay in `dotmaterial`; `CustomDatePickerDialog` stays in the app and imports `DayGrid` from the package.
- Week starts on the same day as the current range picker grid.
- `DatePickerButton` and the context-menu caller need no change because the dialog's public constructor is unchanged.
