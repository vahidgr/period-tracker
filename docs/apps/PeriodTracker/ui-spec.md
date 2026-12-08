# Period Tracker — UI specification

Status: v1 draft, written by the agent in session 1 for the engineer's review. Items marked **Open** need the engineer's decision.

## Principle

One screen per platform. Minimal: show where the user is in their cycle, and let them log a period start in one tap.

## Platforms

| Surface | Platform | Shipped in v1 |
|---|---|---|
| Main screen (`CycleSummaryView`) | iPhone, iPad, Mac | Yes |
| Main screen (`CycleSummaryView`) | Apple Watch | Yes |
| Widget (`PeriodWidget`) | iPhone/iPad Home and Lock Screen | Yes |
| Widget | Mac desktop | Yes (systemSmall, systemMedium) |
| Widget | Watch complication | No (Open) |

Shared across platforms: the view, the view model, the cycle math, the storage format (`period-log.json`).
Different per platform: window and layout sizing, storage location (see Data below).

## Main screen

Layout (top to bottom, centered, vertical stack, 20 pt spacing):

1. **Status block**
   - With data: `Day N` (large, rounded bold), phase name (`Period`, `Follicular`, `Fertile window`, `Luteal`), next-period line.
   - Next-period line: `Next period in N days` / `Next period in 1 day` / `Period expected today` / `Period N days late`.
   - Without data: `No period logged yet` and `Tap below on the first day of your period.`
2. **Primary button**: `Period started today`. Prominent style. Disabled and retitled `Logged today` when today is already logged.
3. **Secondary button**: `Undo last entry`. Disabled when the log is empty. Removes the most recent start.
4. **Error line** (red, footnote): shown only when loading or saving fails: `Could not read saved data.` or `Could not save. Try again.`
5. **Disclaimer** (caption2, secondary): `Estimates only. Not for contraception or medical decisions.`

States:

| State | Behavior |
|---|---|
| Empty | Status block shows the empty message. Undo disabled. |
| Logged, on-cycle | Day, phase, next-period line. |
| Logged today | Primary button disabled. |
| Late | Next-period line shows days late; no alarm styling in v1. |
| Save error | Error line shown; in-memory change kept until next successful save. |
| Corrupt file | Starts empty; error line shown. The file is not overwritten until the user logs or undoes. |

No confirmation dialog for undo in v1. **Open:** should undo confirm?

## Platform layout

- **iPhone** (portrait and landscape): the stack is centered; it scrolls if the height is insufficient. Buttons full-width up to 320 pt.
- **iPad** (all sizes, multitasking): same stack, centered, maximum content width 420 pt.
- **Mac**: default window 360 × 460 pt (`defaultSize`), resizable. Content centered. Standard window chrome.
- **Apple Watch**: stack in a scroll view with the same content; button titles may wrap. The disclaimer may be shortened if space is tight. **Open:** confirm the shorter watch disclaimer.

Input: touch (iPhone, iPad, Watch), pointer and keyboard (iPad, Mac). Buttons are reachable by Tab on Mac.

## Widget

| Family | Content |
|---|---|
| systemSmall | `Day N`, phase, next-period line. |
| systemMedium | Same as small (no extra data in v1). |
| accessoryRectangular | Same as small. |
| Empty | `No period logged` and `Open the app to start`. |

Refresh: a timeline entry at each local midnight. No live updates on logging; the widget refreshes at the next timeline reload.

## Data and sharing

- File: `period-log.json`, a `PeriodLog` (sorted period start days).
- iPhone, iPad, Mac: App Group container `group.devplaceholder.period-tracker` (the widget reads the same file). Mac falls back to Application Support when the container is unavailable.
- Watch: its own Application Support file. **Open:** the Watch does not see iPhone data in v1. Sync is planned (WatchConnectivity or CloudKit). Engineer to choose.

## Cycle math (estimates)

- Default cycle length: 28 days. Average of up to the last 6 intervals between logged starts, rounded, clamped 21–45.
- Period length: 5 days (days 1–5 are `Period`).
- Ovulation: cycle length − 14. Fertile window: ovulation − 5 through ovulation + 1.
- Phases: `Period` (days 1–5), `Follicular` (before the fertile window), `Fertile window`, `Luteal` (after the fertile window).

**Open:** the period length is fixed at 5 and not editable in v1.

## Accessibility and localization

- Dynamic Type supported by system fonts; text wraps.
- Buttons have text labels; no icon-only controls.
- Strings are in code (English only). **Open:** localization is not in v1.

## Acceptance criteria

1. Logging today creates exactly one start for that day, persists it, and updates `Day N` to `Day 1`.
2. Undo removes the most recent start and persists the change.
3. A missing data file shows the empty state; a corrupt file shows the error and an empty state.
4. Next-period text covers today, future, and late cases.
5. Widget shows the same day and phase as the app for the same file.

Tests that cover these: `PeriodCore` package tests (`PeriodLogTests`, `CycleCalculatorTests`, `PeriodLogRepositoryTests`, `PeriodTrackerModelTests`). UI verification on each platform is manual until Xcode MCP is connected (see README).
