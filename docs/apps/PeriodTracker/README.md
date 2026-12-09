# Period Tracker — project handoff

Read this first in any new session. It holds the state of the project, the decisions made, and what is still open. Update the **Session log** and **Status** sections at the end of every session.

## Goal

A minimal menstrual cycle tracker with one screen per platform:

- iPhone and iPad app (SwiftUI, one target)
- Mac app (same target as iPhone)
- Apple Watch app
- Widgets (iPhone/iPad and Mac; Watch complication later)

The app logs the first day of each period and shows the current cycle day, phase, and the expected next period.

Design and behavior: [ui-spec.md](ui-spec.md).

## Repository layout

```
period-tracker/                       iOS + macOS app target (existing Xcode project)
  MyApp.swift, ContentView.swift      single-screen app
  period-tracker.entitlements         App Group for widget sharing
period-tracker Watch App/             watchOS app (new)
  PeriodWatchApp.swift
PeriodWidgets/                        WidgetKit extension (new)
  PeriodWidgets.swift
  PeriodWidgets.entitlements
Packages/PeriodCore/                  shared Swift package (logic, storage, view model, shared view)
  Sources/PeriodCore/domain/          PeriodLog, CycleStatus, CycleCalculator
  Sources/PeriodCore/data/            PeriodLogRepository (JSON file)
  Sources/PeriodCore/presentation/    PeriodTrackerModel (@Observable), CycleSummaryView
  Tests/PeriodCoreTests/              Swift Testing suites (24 tests)
period-tracker.xcodeproj/             existing project; new targets are not wired yet (see below)
docs/apps/PeriodTracker/              this handoff + ui-spec.md
docs/ai-guidelines/                   workspace guidelines (AGENTS.md)
```

## Architecture

- `PeriodLog` (value type): sorted period start days, normalized to the start of each day.
- `CycleCalculator` (pure functions): cycle length, `CycleStatus` for a date.
- `PeriodLogRepository`: JSON file read and atomic write. `defaultFileURL(appGroupID:)` chooses the App Group container or Application Support.
- `PeriodTrackerModel` (`@MainActor`, `@Observable`): the only state object the UI uses. Actions: `logPeriodStartToday()`, `undoLastStart()`. Dates come from an injected clock.
- `CycleSummaryView`: the shared screen used by the iOS/macOS and Watch targets.
- App, watch, and widget files are thin composition only.

## Status

| Piece | State |
|---|---|
| `PeriodCore` package | Done. `swift build` passes; `swift test` passes (24 tests in 4 suites). |
| iOS/macOS app code | Written. Type-checks with `swiftc` against the package (see Verification). |
| Watch app code | Written. Type-checks with `swiftc`. |
| Widget code | Written. Type-checks with `swiftc`. |
| Xcode targets for Watch and Widget | **Not created.** The project file is not edited for them. |
| Package link in the app target | **Not done.** The app imports `PeriodCore`, so it does not build until the package is linked. |
| Entitlements in Xcode build settings | **Not done.** Set `CODE_SIGN_ENTITLEMENTS` for the app and widget targets. |
| Xcode MCP build and UI checks | **Not run.** Xcode MCP is not connected in session 1. |
| Cross-device sync (iPhone ↔ Watch ↔ Mac) | Not started. |

## Xcode setup (to finish wiring)

1. **Link the package to the app target** `period-tracker`: File > Add Package Dependencies > Add Local… > `Packages/PeriodCore`. Add the `PeriodCore` product to the app target.
2. **Set entitlements** on `period-tracker`: Build Settings > Code Signing Entitlements = `period-tracker/period-tracker.entitlements`. Add the App Groups capability with `group.devplaceholder.period-tracker` if Xcode asks.
3. **Create the Watch target**: File > New > Target > watchOS > App. Name `period-tracker Watch App`. Replace its generated files with `period-tracker Watch App/PeriodWatchApp.swift`. Link `PeriodCore`. Make sure the watch app is embedded in the iOS app.
4. **Create the widget target**: File > New > Target > Widget Extension. Name `PeriodWidgets`. Replace the generated files with `PeriodWidgets/PeriodWidgets.swift`. Set entitlements to `PeriodWidgets/PeriodWidgets.entitlements`. Link `PeriodCore`. Make sure it is embedded in the app.
5. Build each target for an iPhone simulator, an iPad simulator, a Mac, and a Watch simulator.

The project file uses a format this session could not verify (`project.xcproj`, Xcode 27). Hand-editing it was avoided on purpose.

## Decisions made (session 1)

- Stack: Swift 6 (toolchain 6.4.2), SwiftUI, WidgetKit, Swift Testing, Swift Package Manager. Matches the existing project's SwiftUI convention.
- Shared logic is in one local package, `PeriodCore`, so it is tested with `swift test` without Xcode.
- Default cycle 28 days; period length 5; luteal 14 days; averaging window 6; clamp 21–45.
- Data is local per device. The widget shares data with the iPhone/Mac app through the App Group. The Watch keeps its own file.
- Undo removes only the most recent start; no confirmation.
- Disclaimer text on the main screen: not for contraception or medical decisions.

## Open questions for the engineer

1. **Sync:** should iPhone, Watch, and Mac share one log? Options: WatchConnectivity (iPhone ↔ Watch only), or CloudKit (all devices, needs iCloud capability and a container).
2. **Watch complication:** is a Watch widget needed in v1?
3. **Undo confirmation** and **period length** setting: keep fixed in v1, or add?
4. **Bundle ID and App Group** `group.devplaceholder.period-tracker` are placeholders from the existing project. Confirm the final identifiers before signing.
5. **Workspace process:** `AGENTS.md` and `docs/ai-guidelines/` ask for Xcode MCP builds, per-package reporter agents, a `.planning/` folder, and a commit per increment. Session 1 followed your latest instruction (a simpler flow). Confirm whether that stands, or whether these gates must apply to this project.
6. **Other in-progress work:** `tools/beaver/` and `period-tracker/Animations/Beaver/` (mascot animations) were created by someone else during session 1. They are not touched by this work and are not wired into the app.

## Verification

Run from `Packages/PeriodCore`:

```sh
swift build
swift test
```

Result in session 1: build complete, 24 tests passed.

App, widget, and watch files were type-checked with `swiftc -typecheck` against the iOS, macOS, and watchOS 27 SDKs, with `PeriodCore` compiled as a module. This is not a full app build. It cannot replace the Xcode MCP build for iPhone, iPad, Mac, and Watch that the workspace guidelines require.

## Session log

- **Session 2 (2026-12-08):** UI iteration 1. Updated ui-spec (v1.1). Added `CyclePresentation` rules (progress, next-period text, phase accent) with 8 tests. Added shared `CycleRing` and `EmptyCycleRing` views. Restyled `CycleSummaryView` (ring hero, tinted buttons, wash background). Restyled the widget (small: ring; medium: ring + next period; accessory: progress bar). Fixed a macOS widget compile break (accessory family). Package: 32 tests pass. Xcode MCP still not connected, so the Xcode build gate is not met. Review findings in `.code-review/ui-iteration-1.md`. Not committed.
- **Session 2, no-scroll:** Removed the scroll view on every platform. New `CycleLayout` rule sizes the beaver and ring from the space the text and buttons leave (7 tests). The ring scales its text with its size. Mac window minimum 300 × 400 in the app. ui-spec v1.2. Package: 54 tests pass. Watch fit is blocked on a decision (ui-spec open item 6). Not committed.

- **Session 2, later:** Added sad-path logging (`ObservabilityService`, OSLog-backed, injected into the repository and model). Wired the Lottie beaver above the ring on iPhone, iPad, and Mac; Lottie is linked only for iOS and macOS, so Watch shows the ring alone. Beaver JSON moved into `PeriodCore` resources. Package: 47 tests in 6 suites pass. `swift build` passes for iOS simulator and watchOS simulator. Not committed.

- **Session 1 (2026-12-08):** Created `PeriodCore` package with domain, storage, view model, shared view, and 24 tests. Wrote iOS/macOS app, Watch app, and widget sources. Wrote this handoff and the UI spec. Did not edit the Xcode project file. Did not commit. Noticed the untracked `tools/beaver/` and `Animations/Beaver/` files from another source.

- **Session 3 (2026-12-09):** Engineer decisions, recorded in ui-spec v2.2 "Decisions": (1) PeriodCore keeps its existing layout (`presentation/View/…/Scenes/`, flat scene files) as an explicit exception to `docs/ai-guidelines/architecture.md` for this work; (2) the Watch shows full iPhone parity, widgets keep the period-only sky; (3) DEBUG cycle picks write the saved log so they sync. Design work for the no-data landscape started: proposals in `.planning/nodata-sky/`. Nothing committed yet.

## Next steps

1. Finish the Xcode setup above (or connect Xcode MCP and let the agent do it).
2. Answer open questions 1–5.
3. Build and run on each platform; fix layout issues from the UI spec.
4. Add Watch complication and cross-device sync once decided.
5. Commit in small increments once the engineer confirms the commit plan.
