---
status: approved
pr: []
depends: [0017]
supersedes: []
superseded_by: []
---

# 0018: Backlog growth chart

## Why

- The Insights tab shows how old the backlog is, but not whether it grows or shrinks, so there is no way to tell if more is added than gets done.
- The Wait to schedule card shows a correct number that leads to no action, and takes the space of something more useful.

## Scope

In:

- A chart of tasks created and finished per week in the Backlog section of the Insights tab.
- Removal of the Wait to schedule card and its calculation.

Out:

- Flagging blocked, urgent, deadline or old tasks. That is a separate change to the Backlog screen or the completion flow.
- Recording deleted tasks.
- Per-project growth, and filtering by the date picker or the filter bar.
- Changes to On time, Open task age and pace.

## Design

### Nine calendar weeks, including the current one

The chart shows the current week and the 8 before it. Weeks start on the day set in `Settings.firstDayOfWeek`. These weeks always fall inside the existing 63-day insights window, so finished tasks reuse the completions that pace already loads. The current week is labelled "This week", because its numbers are still incomplete.

Rejected: blocks of 7 days counted back from today. Every bar would change daily and would not match weeks elsewhere in the app.

### Two bars per week and one total

Each week has a bar for created and a bar for finished tasks on a shared scale, with a legend. The section shows the net change over all 9 weeks in words, for example "51 more created than finished", "12 more finished than created" or "As many created as finished". Exact numbers per week appear in a tooltip and as a semantic label, so the chart does not depend on colour alone.

Finished uses the primary colour and created a muted one. Growth is not marked as good or bad: the backlog also holds ideas that are meant to stay.

Rejected: one net bar per week. It cannot tell a busy week from an empty one.
Rejected: a chart package. Two rows of simple bars do not justify a dependency.

### Both sides count the same set of tasks

- Tasks in inactive projects are left out of both sides. Tasks without a project count.
- Done tasks without a completion date are left out of both sides. Otherwise they would count as created and never as finished.
- A task finished in the window counts as finished even when it was created before it.

### Deleted tasks are not counted

Deleting a task removes it from the week it was created in, so cleaning up the backlog also lowers past weeks. The chart's caption says that deleted tasks are not included.

Rejected: logging deletions. It needs a schema change and cannot recover earlier ones.

### Layout

The chart is a full-width card in the Backlog section, above Open task age, which also becomes full width. When there are no created or finished tasks in the 9 weeks, the chart is replaced by a short text.

## Risks

- R1: Week boundaries across a daylight saving change could shift by an hour and move tasks near midnight to the wrong week. `startOfWeek` subtracts a fixed duration, so it is affected.
- R2: One very busy week could make the other bars too small to read.
- R3: The chart could overflow or have unreadable week labels on a phone.

## Plan

1. `test(history): define weekly backlog growth` (`test/features/history/domain/`)
2. `feat(history): add backlog growth chart` (`lib/features/history/`, `lib/features/common/data/repositories/interfaces.dart`, matching tests)

## Verification

- A1: Tasks are counted in the right week for both week-start settings, including the first and last moment of a week — unit tests.
- A2: Weeks without tasks appear as zero, and there are always 9 weeks — unit test.
- A3: Inactive projects and done tasks without a completion date are left out of both sides — repository and provider tests.
- A4: The net text is right for growth, shrinkage and no change — widget test.
- A5: The empty text appears without data, and per-week numbers are available as semantic labels — widget test.
- A6: No wait-to-schedule code remains — search of `lib` and `test`, and `flutter analyze` passes.
- R1: unit test with tasks around midnight after a daylight saving change.
- R2: accepted, the tooltip and semantic label give the exact numbers.
- R3: widget test at 360 px width.

## Assumptions

- Subtasks count as separate tasks, as in the other insights.
- The chart needs no event tracking, so it shows all 9 weeks immediately.
