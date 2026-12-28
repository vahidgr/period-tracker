# Period Tracker

A minimal menstrual cycle tracker. One screen per platform: log the first day of your period, and see your current cycle day, phase, and the expected next period.

**Platforms:** iPhone, iPad, Mac, Apple Watch, and widgets (iPhone/iPad and Mac).

> Estimates only. Not for contraception or medical decisions.

## Features

- One-tap "Period started today" logging, with undo for the last entry.
- Current cycle day and phase: Period, Follicular, Fertile window, Luteal.
- Next-period estimate, including "days late" when a period is overdue.
- Home Screen widget ("Period Sky"): on period days, a rain or thunderstorm scene and "Day N". Blank on other days. Shares data with the iPhone/Mac app.

## Repository layout

```
period-tracker/                 iPhone/iPad/Mac app (SwiftUI)
period-tracker-watchos Watch App/ Apple Watch app
period-tracker-widget/       WidgetKit extension (Period Sky)
Packages/PeriodCore/            shared Swift package: cycle math, storage, view model, shared screen
docs/apps/PeriodTracker/        handoff notes and UI specification
```

`Packages/PeriodCore` holds the logic and the shared screen (`CycleSummaryView`). The app, Watch, and widget targets are thin wrappers around it.

## How it works

- **Cycle estimate:** default 28-day cycle, averaging up to the last 6 intervals between logged starts (clamped to 21–45 days).
- **Period length:** 5 days.
- **Ovulation and fertile window:** ovulation is cycle length minus 14 days; the fertile window runs from 5 days before ovulation to 1 day after.
- **Storage:** a JSON file (`period-log.json`). iPhone, iPad, and Mac share it through an App Group so the widget can read it. The Watch keeps its own copy for now.

## Requirements

- Xcode 27.2 or later
- Swift 6.4 toolchain
- iOS/iPadOS 26+, macOS 26+, watchOS 26+ (package minimums)

## Getting started

```sh
git clone <this repo>
cd period-tracker
open period-tracker.xcodeproj
```

The Watch and widget targets and the package link are set up in the Xcode project. For the current status and known gaps, see [docs/apps/PeriodTracker/README.md](docs/apps/PeriodTracker/README.md#status).

## Testing

The shared logic has its own test suite (Swift Testing, 24 tests):

```sh
cd Packages/PeriodCore
swift build
swift test
```

App UI is not covered by automated tests yet. It needs an Xcode build on each platform.

## Documentation

- [Project handoff and status](docs/apps/PeriodTracker/README.md): decisions, open questions, session log.
- [UI specification](docs/apps/PeriodTracker/ui-spec.md): screen states, platform layouts, widget behavior, acceptance criteria.

## Status

Early development. The shared package and app code are written and tested at the logic level. The Xcode targets, sync between devices, and on-device verification are still in progress.
