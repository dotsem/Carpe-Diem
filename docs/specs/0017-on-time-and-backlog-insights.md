---
status: approved
pr: []
depends: []
supersedes: []
superseded_by: []
---

# 0017: On time and backlog insights

## Why

- Lead time and plan accuracy follow the history date picker, while pace uses a fixed window. A quiet week leaves a handful of tasks, and the "since tracking began" label is wrong.
- Most tasks get a date when they are created, so the idea → scheduled median is always `<1d`.
- Plan accuracy counts today's unfinished tasks as misses, and counts tasks that were dated automatically by starting or completing them as planned.
- Moves per task misses most slipping, because late tasks usually stay overdue instead of being rescheduled.

## Scope

In:

- An On time card and a Backlog card on the history Insights tab.
- A fixed 63-day window for the whole tab.
- Removal of lead time, plan accuracy and moves per task, including their models, queries and tests.

Out:

- The pace calculation and its lists, including dormant projects and holiday periods.
- Schema changes and changes to event logging.
- The date picker's effect on the Dashboard and History tabs.

## Design

### On time is measured against the first planned day

The first planned day is the target of the task's first `schedule` event. Later moves do not change it, so rescheduling never improves the score.

- A done task is on time when it was completed on or before that day. Otherwise it is late by the number of calendar days between them.
- An open task whose first planned day is before today is late by the days so far, even if it was moved to a future date.
- An open task planned for today or later is not counted yet.
- An open task that is back in the backlog (no date) is not counted.
- A task belongs to the window when its first planned day is on or after the window start.

Rejected: measuring against the latest date. Moving a task every day would score 100%.
Rejected: counting done tasks only. A task that is never finished would never lower the score.

### Planned ahead and added same day are separate scores

A task is planned ahead when its first `schedule` event happened on a calendar day before the planned day. Otherwise it was added the same day. The card shows one percentage and task count for each. A group without tasks shows `–`. There is no combined score, because same-day tasks are finished on time more often and would hide poor planning.

### Automatically dated tasks do not count for On time

Starting or completing an undated task sets its date to today. That is not a plan. The event log has no origin field, but both events are written in the same update. A task is automatically dated when its first `schedule` event targets the day it was logged and a `status` event to a status other than todo was logged within one second of it.

Rejected: an origin column on `task_events`. It needs a migration and cannot classify existing events.

### Projects are ranked by average days late

The card lists up to 3 active projects with the highest average days late, with on-time tasks counting as 0. A project needs at least 5 counted tasks, and an average that rounds to 0.0 is left out. The ranking uses both groups together, since splitting it leaves too few tasks per project.

### Backlog shows waiting time and current age

- **Wait before scheduling**: median days from creation to the first `schedule` event, for events inside the window. Tasks dated within one minute of creation never waited and are left out. Automatically dated tasks do count here, since they left the backlog.
- **Open task age**: median days since creation of all open undated tasks, plus their count. This is a current snapshot, so the window does not apply. Tasks in inactive projects are left out.

### The tab ignores the date picker

The window equals the pace window (`velocityBaselineDays + velocityRecentDays`). The insights provider no longer takes a range. The On time card states its period: "Last 9 weeks", or "Since <date>" while tracking started inside the window. The existing "collecting data" text stays for when there are no events.

## Risks

- R1: Slow writes could put the two events of an automatic date more than a second apart, so the task counts as added same day.
- R2: Removing the range from the provider could leave stale insights after a task changes.
- R3: Calendar-day differences across a daylight saving change could be off by one.

## Plan

1. `test(history): define on time and backlog rules` (`test/features/history/domain/`)
2. `feat(history): replace lead time and plan accuracy insights` (`lib/features/history/`, `lib/features/common/data/repositories/interfaces.dart`, matching tests)

## Verification

- A1: On time follows the rules for done, open, moved, unscheduled and due-today tasks — unit tests.
- A2: Planned ahead and added same day are scored separately — unit tests.
- A3: Automatically dated tasks are left out of On time but count for the backlog wait — repository test against a real SQLite database.
- A4: The project ranking honours the minimum task count, active projects and order — unit tests.
- A5: Backlog wait leaves out tasks dated at creation, and open age leaves out inactive projects — unit and repository tests.
- A6: Changing the date picker does not change the Insights tab — provider test.
- A7: The cards show the right period, empty and no-data text — widget test.
- A8: No lead time, plan accuracy or slip code remains — search of `lib` and `test`, and `flutter analyze` passes.
- R1: accepted, both events are written in one transaction, normally milliseconds apart.
- R2: provider test that a history reload refreshes the insights.
- R3: unit test with a late task across a daylight saving change.

## Assumptions

- Tasks that already had a date when tracking began are left out of On time and the backlog wait, because the moment they were planned is unknown.
- Days start at midnight, as in the rest of the app.
- Subtasks count as separate tasks, and tasks without a project count in the overall scores.
- Tasks deleted by history cleanup are gone from these scores. No separate archive is kept.
