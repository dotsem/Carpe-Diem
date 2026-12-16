---
status: approved
pr: []
depends: []
supersedes: []
superseded_by: []
---

# 0015: Bulk task replanning

## Why

- The bulk bar disables scheduling when every selected task is already planned, so users have to move those tasks individually or open bulk edit.
- Backlog and project selections can contain tasks planned for different dates, so **Next Day** needs a shared date to have a clear destination.

## Scope

In:

- Date-aware scheduling actions in the task bulk bar on the Backlog and Project Detail screens.
- A date picker for rescheduling a selection with multiple planned dates.
- Shared shortcut and target-date calculation for the task context menu and bulk bar.

Out:

- Changes to the task context menu’s reference date, labels, or dialogs.
- Changes to keyboard shortcuts or the bulk edit dialog.
- Changes to scheduling, subtask cascade, or undo rules.

## Design

### The selected tasks determine the scheduling actions

Use the distinct calendar dates from the selected tasks’ scheduled dates. Compare dates by year, month, and day. Unplanned tasks do not contribute a date.

| Planned dates in the selection | Scheduling actions |
| --- | --- |
| None | **Today**, **Tomorrow** |
| Today only, Monday through Thursday | **Tomorrow** |
| Today only, Friday through Sunday | **Tomorrow**, **Next Week** |
| One date other than today | **Today**, **Next Day**. Show **Today** once when both actions land on today. |
| Two or more dates | **Replan…** |

Rejected: Open a date picker for every planned selection. This adds a step to common moves such as pushing today’s tasks to tomorrow.

### Both surfaces share shortcut rules

Share a pure calculation that takes today and an optional reference date and returns the available shortcuts with their target dates. **Tomorrow** is the calendar day after today, **Next Day** is the calendar day after the reference date, and **Next Week** is the upcoming Monday when the reference date is today and today is Friday through Sunday.

The context menu passes the viewed planner date for a planned task and an absent reference date for an unplanned task. The bulk bar passes the shared planned date or an absent reference date for an all-unplanned selection. Mixed planned dates and the **Today**/**Next Day** deduplication are bulk-bar rules. Each surface renders its own controls and runs its existing scheduling flow.

### Each action applies one date to the whole selection

Apply the destination to all selected tasks, including unplanned tasks and tasks already on the destination date. Use the existing bulk scheduling operation so that eligible unplanned subtasks follow its current cascade rules and the change can be undone as one action.

**Replan…** opens the existing date picker on today and uses the same allowed range as the task context menu’s date picker. Confirming applies the chosen date to the selection captured when the picker opened. Dismissing the picker leaves dates and selection intact. A successful scheduling action clears the selection as it does today.

Keep the existing selection count, clear action, and Edit, Group, and Delete controls.

## Risks

- R1: The planner’s displayed date or elapsed 24-hour arithmetic can produce the wrong destination for **Next Day**, especially across daylight saving changes.
- R2: A selection change while the date picker is open can apply the chosen date to the wrong tasks.

## Plan

1. Add a failing bulk-bar regression test and test the shared date rules with a fixed reference date before implementing them.
2. Connect the context menu and bulk bar to the shared calculation, wire the bulk picker, then run the affected tests and static analysis.

## Verification

- A1: The Backlog and Project Detail bulk bars show the scheduling actions in the selection table. Check the date rules and bulk-bar widget behavior.
- A2: A shared planned date determines the actions for a mixed planned and unplanned selection, and all selected tasks receive the chosen date. Check the bulk scheduling integration.
- A3: **Replan…** opens the shared picker for multiple planned dates. Confirmation applies one date and clears the selection. Dismissal leaves dates and selection intact. Check the picker interaction in the bulk bar.
- A4: Edit, Group, Delete, and clear selection retain their behavior. Check the existing bulk-bar widget coverage.
- A5: The context menu still uses the viewed planner date for planned tasks and offers its existing subtask choices. Check the context-menu regression coverage.
- R1: Check destination dates with a fixed reference date across calendar boundaries and with a different date displayed in the planner.
- R2: Check the picker interaction against the task IDs captured on open.

## Assumptions

- The picker starts on today because the selected tasks have no shared planned date.
- The task context menu’s planning range remains the source for picker bounds.
