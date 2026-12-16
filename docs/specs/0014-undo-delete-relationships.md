---
status: approved
pr: []
depends: [0009]
supersedes: []
superseded_by: []
---

# 0014: Restore relationships and history when undoing deletes

## Why

- SQLite clears foreign keys and deletes related rows when a project, label or task is deleted. Undo currently leaves some of that data missing.
- Task deletion cascades to task events. Lost events change the schedule and status history used by History Insights. [Issue #193](https://github.com/dotsem/Carpe-Diem/issues/193)

## Scope

In:

- Undo and redo for project, label, single-task, subtask and bulk-task deletes.
- Restore project assignments, direct label and tag links, blocker links and the original task events.

Out:

- Soft deletes, schema migrations and permanent history cleanup.

## Design

### Capture at the point of deletion

The SQLite repository captures the deleted row and its foreign-key effects immediately before deleting it inside the existing undo transaction. The undo command retains the inverse operation. Restore original database values, including event IDs and timestamps. Targeted restoration avoids rewriting unrelated links, changing surviving rows' timestamps, or generating new events.

### Reverse compound deletes

Capture each task as it is deleted, after any preceding deletes in the same compound command. Undo in reverse order. A task deleted after its blocker is restored before the blocker's undo restores their link. A task deleted before its blocker is restored after the blocker is already present. Redo takes a fresh snapshot in the same order as the initial delete.

## Risks

- R1: A late restore failure could leave part of a compound delete undone.
- R2: Undo could restore a task's visible fields while losing or duplicating the events used by History Insights.

## Plan

1. test(undo): reproduce missing relationships and task history against in-memory SQLite (transactional undo tests).
2. fix(undo): restore the captured rows and foreign-key effects through existing delete commands (undo commands and SQLite repositories).

## Verification

- A1: Undo restores project assignments and both kinds of label links, and redo clears them — SQLite delete integration tests.
- A2: Undo restores task relationships for individual and compound task deletes in either deletion order — SQLite delete integration tests.
- R1: The transaction rolls back when any restore step fails — transactional undo tests.
- R2: Restored task events match the original rows exactly across repeated undo and redo — SQLite delete integration tests.

## Assumptions

- Undo restores dependencies that still exist. Permanent cleanup may remove a row independently of the undo stack.
