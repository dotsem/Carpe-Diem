---
status: approved
pr: []
depends: [0015]
supersedes: []
superseded_by: []
---

# 0016: Bulk selection on the home page

## Why

- Backlog and Project Detail can select tasks and act on them in bulk, but the home page cannot. Rescheduling, editing or moving several of today's tasks takes one action per task.
- Kanban moves one card per drag. Moving a group of tasks to another status takes one drag per task.

## Scope

In:

- Task selection in the home list view and the home kanban board.
- The existing task bulk bar on the home page.
- Dragging a selection in the list view and on the kanban board, including dragging it into another kanban column.

Out:

- Touch selection (long-press). Desktop only for now; leave a `// TODO:` where selection starts.
- New bulk bar actions, including a bulk status or complete action.
- Pending-completion timers for bulk changes.
- Changes to selection on Backlog and Project Detail.

## Design

### Selection mode starts with the first selected task

Selection starts with Ctrl/Shift/Meta-click on a card or with a **Select** entry in the task context menu. Shift-click selects a range, as on Backlog. While at least one task is selected:

- Every card's status indicator becomes a checkbox, using `TaskStatusIndicator`'s existing selection rendering.
- A plain click toggles a card's selection instead of opening it.
- The task bulk bar appears.
- Esc, the bar's clear action, or deselecting the last task ends selection mode.

Parent and subtask selection follows `TaskSelectionUtils`, as on Backlog.

Rejected: a checkbox shown on hover. It either replaces the complete circle, so a card can never be completed by mouse because the pointer is always over it, or it crowds the card next to the circle. It also has no touch equivalent.
Rejected: checkboxes shown while Ctrl is held. Ctrl starts the app's shortcuts, so checkboxes would flash on every shortcut, and the board would need a global key listener that rebuilds every card.
Rejected: a status indicator that stays a single-task action during selection. One control with two meanings inside a mode makes it easy to complete a task by accident.

### Only the bar and dragging act on several tasks

The bulk bar is `TaskBulkActionsBar` with its current actions. Its date shortcuts follow 0015. No bulk action uses the pending-completion timer. The context menu stays a single-task action on the card it was opened for.

The selection clears when the planner date changes or when the user switches between list and kanban. This matches Backlog clearing its selection when the tab changes.

### Dragging a selected card moves the whole visible selection

- Dragging a selected card moves every selected task that is visible in the current view. Selected tasks that are filtered out or collapsed stay where they are.
- Dragging an unselected card moves only that card and keeps the selection.
- The drag preview reuses `TaskPlatformDraggable(selectedCount:)` and `TaskDragProxy`, as on Backlog.
- The moved tasks land as one block at the drop index, in their current relative order. Kanban columns come in board order, then each task's position within its column.

The list view and reordering within a kanban column use `TaskReorderActions.dispatchReorder` with the selection, so the reorder is saved as one bulk command.

### Moving a selection to another kanban column is one command

A new `TaskNotifier` bulk action sets the target status and new positions for all moved tasks in one command, so undo restores the whole move in one step. It uses the same status update logic as `updateTaskStatus` for each task. After the command:

- If the move finishes the last open subtasks of a parent, prompt once per distinct parent, as a single drop does today.
- The selection clears.

A drop on a column computes the block from the whole board's selection, not only the tasks in that column.

## Risks

- R1: A drop on one column builds its `nodes` from that column only, so `handleMultiReorder` does not see selected tasks in other columns and moves fewer tasks than selected.
- R2: Looping over the single-task status update creates one undo entry per task and brings back the partial-undo bugs fixed in #201.
- R3: The new bulk status action can drift from `updateTaskStatus`, so a bulk move to Done behaves differently from a single drop.
- R4: `kanban_column.dart` (291 lines) and `home_screen.dart` (241 lines) are close to the 300-line limit, and the selection wiring will push them over it.

## Plan

1. Write failing tests for the bulk status-and-position command: status, positions, one undo entry, and one parent prompt per distinct parent. Then implement the command.
2. Add the selection state and mode to the home page. Ask before splitting `home_screen.dart` or `kanban_column.dart` if either goes over the limit.
3. Wire selection into the list view and kanban cards: checkbox, click rules, the context-menu **Select** entry, and Esc.
4. Wire multi-drag: `selectedCount` on the draggables, `dispatchReorder` for the list and same-column moves, and the new command for cross-column drops.
5. Run the affected tests, `dart format .` and `flutter analyze`.

## Verification

- A1: Ctrl/Shift/Meta-click or context-menu **Select** starts selection mode. Cards show checkboxes, a plain click toggles, and Esc or emptying the selection ends the mode. Check with home list and kanban widget tests.
- A2: The bulk bar appears with its 0015 actions while tasks are selected. The selection clears when the planner date or the layout changes. Check with home screen widget tests.
- A3: Dragging a selected card moves the visible selection as one block at the drop index, in order. Dragging an unselected card moves only that card and keeps the selection. Check with reorder unit tests and drag widget tests.
- A4: A cross-column drop sets status and positions for the whole selection, and one undo restores it. Check with the bulk command tests.
- R1: Check a cross-column drop with selected tasks in two source columns.
- R2: Check the undo stack length after a multi-task cross-column drop.
- R3: Check that a bulk move to Done and a single drop to Done produce the same task state.
- R4: Check the line counts after implementation.

## Assumptions

- `handleMultiReorder` skips selected tasks that are not in `nodes`, so hidden selected tasks staying put needs no new code.
- Bulk completion in the list view is not needed now. It needs a bar action, which is out of scope.
- Touch selection will use long-press when mobile becomes a target.
