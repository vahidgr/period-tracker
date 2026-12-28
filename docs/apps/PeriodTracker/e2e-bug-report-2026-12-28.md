# E2E bug report: 2026-12-28

Status: **complete for iPhone 17 and Apple Watch Ultra 4**. Widget checked on the iPhone 17 Home Screen. iPad and Mac were not run. Nothing here has been fixed or committed.

Evidence (scratchpad, not in the repo): `/private/tmp/period-e2e/` (`watch-*.png`, `widget-home*.png`) and the interaction artifacts under `ActionArtifacts/`.

## Coverage

| Target | Built (Xcode MCP) | Launched | Interacted | Notes |
|---|---|---|---|---|
| iPhone app (`period-tracker`, iPhone 17, iOS 27.3) | Yes | Yes | Yes | Logging, undo, DEBUG Cycle, Time, State, Reset, relaunch persistence |
| Watch app (`period-tracker-watchos Watch App`, Apple Watch Ultra 4, paired with iPhone 17) | Yes | Yes | Yes | Page 1 and page 2, log, undo. Sync not verified (see W1) |
| Widget (`Period Sky`, iPhone 17 Home Screen) | Yes | Yes | Yes | Placed on Home Screen; empty and logged states checked (see X1, X2) |
| iPad, Mac, Lock Screen widget | No | No | No | Not run |

Simulator notes: the device-interaction blocker from the earlier partial run is gone. A stale session from a previous attempt was closed first. The iPhone 17 is paired with the Ultra 4 (`73B251DE`). Its pair was re-activated during the sync test.

## Bugs found

Severity: **High** = core flow or data sync broken. **Medium** = wrong user-visible state. **Low** = cosmetic, spec drift, or minor.

### Widget

**X1. Widget does not refresh after the log changes (Medium, likely cause found).**
- Repro: placed the Period Sky widget with an empty log (blank), then logged a period on the iPhone (DAY 1, Period · Thunderstorm). Returned to the Home Screen, and the widget was still blank after several seconds.
- Expected (`ui-spec.md`, widgets section): period day shows the rain/thunderstorm scene and `Day 1`.
- Cause: no code in `Packages/`, `period-tracker/`, or `period-tracker-widget/` calls `WidgetCenter.shared.reloadAllTimelines()` or `reloadTimelines(ofKind:)`. The widget only updates at its own scheduled reloads (00:00, 06:00, 18:00).
- Fix: call a widget reload after each save, then re-check on the Home Screen.

**X2. Blank widget renders as a solid white square (Medium, cause unknown).**
- Repro: empty log, widget on the Home Screen. The square is opaque white, with no label text.
- Expected: no scene and no text (`ui-spec.md`). The code's blank state is `Color.clear` (`period-tracker-widget/PeriodWidgets.swift:108`, `:133`), so this should be transparent.
- Cause not determined. It may be a stale snapshot tied to X1, or a rendering issue in the containerBackground. Re-check after X1 is fixed.

### iPhone app

**P1. WatchConnectivity send fails on every change (High).**
- Repro: after launch with the Watch booted and paired, each log change (Period started today, Undo) logged `sync.companion.failed: WatchConnectivity session has not been activated.` The log shows `[WC] WCSession has not been activated` and `WCErrorCodeSessionNotActivated`.
- Re-activating the simulator pair (`simctl pair_activate`) did not fix it. The Watch side activated (it logged `Application context data is nil`), but the iPhone side never reached `activated`.
- Code: `startCompanionSync` calls `channel.activate()` (`Packages/PeriodCore/.../PeriodTrackerModel.swift:81`), and `send()` in `WatchConnectivityPeriodLogChannel.swift` does not wait for or check activation. A send before activation fails, and nothing retries after activation.
- Fix candidates: queue the latest snapshot until `activationDidComplete` fires, and send it again from that callback. Also confirm activation completes on the iPhone in this simulator pair.

**P2. Error capsule shifts the hero and buttons up (Low).**
- Repro: State → Save error. The `DAY` label moves from y 453 to 413, and the buttons from y 672 to 632. Same with Load error.
- Expected: layout stays put and the capsule sits in its own slot.
- Fix: reserve space for the capsule, or pin the hero and buttons so the error does not reflow them.

**P3. Load error leaves "Period started today" enabled (Low, needs decision).**
- Repro: State → Load error. The primary button stays enabled. Tapping it writes a new log, which could replace data the app could not read.
- Expected: the engineer decides whether a save should be blocked while the file is unreadable. Flagging it for that decision, not as a confirmed data-loss path.

**P4. Sunny glow sits under the DEBUG toolbar (Low, DEBUG only).**
- Repro: Time: Day. The sun glow is at the top-right, behind the Reset button.
- Visual only, and only in DEBUG builds.

**P5. Undo tap right after a relaunch was lost once (Unverified).**
- Repro: relaunched, then tapped Undo about 30 seconds later. The first tap did not register, and the file was unchanged. A second tap worked.
- Not reproduced reliably, and it may be the test harness, not the app. Recheck with a deliberate wait after launch.

### Apple Watch

**W1. Watch does not receive an iPhone undo (High, consequence of P1).**
- Repro: iPhone and Watch both showed today logged. Undo on the iPhone (with P1 still failing) left the Watch on `0 days since period` after 25+ seconds and after relaunching the Watch app.
- Expected (`ui-spec.md`, sync acceptance): an undo on either device removes the entry on the other.
- Only the iPhone-side send failure is confirmed. I could not read the Watch-side logs, so the receive path is unverified.

**W2. Watch shows `0 days since period` on day 1 (Low, spec mismatch and inconsistent).**
- Repro: iPhone shows `DAY 1`; Watch page 1 shows `0 days since period` for the same log.
- Expected: `DAY N` with 1-based numbering, matching the iPhone and the widget (`ui-spec.md`, widgets rule).
- The text change is deliberate (commit `79c0f90`, "Show only the day count on the watch weather page"), but it uses a different count and wording from the spec.

**W3. Watch page 1 with no data is empty, and the spec says otherwise (Low, spec drift).**
- Repro: empty log, Watch page 1. Only the moor scene. No `No period logged yet`, no `Tap below…`, no disclaimer.
- Code: `CycleSummaryView.swift:118–119` says an empty page is intended.
- `ui-spec.md` (v2.2) says Watch page 1 carries the weather hero and disclaimer. Decide which is correct and update the spec or the code.

**W4. Watch page 1 has no phase, next-period line, or disclaimer (Low, spec drift).**
- Same cause as W3. The spec's Watch parity (v2.2) lists these items, and the current Watch build shows only the day count.

**W5. Watch page 2 works (verified, not a bug).**
- `Period started today` → `Logged today` (disabled), and `Undo last entry` becomes enabled. Page 2 fits the 41 mm-class layout I could check visually (Ultra 4 49 mm). The 41 mm fit from `ui-spec.md` open item 5 is not verified.

### Verified working (iPhone 17)

- Launch empty state matches the spec.
- `Period started today` → `DAY 1`, `Period · Thunderstorm` at 02:03 (night), and `Logged today` disabled.
- Undo returns to the empty state.
- DEBUG Cycle: Period (DAY 2, Period · Thunderstorm), Late (DAY 28, Luteal · Red sky at night, Period 3 days late), No data (empty), No period (DAY 12, Follicular · Clear night).
- DEBUG Time: Day shows the sunny scene without changing the log.
- DEBUG State: Save error (`Could not save. Try again.`) and Load error (`Could not read saved data.`) capsules appear.
- Reset restores Live state and the pre-pick log.
- The log persists across a relaunch (`Logged today` still shown).

### Launch logs (environment, not app bugs)

- `sync.fetch.failed: This request requires an authenticated account` on every launch. The simulator has no iCloud account. The app logs it and continues, but the user sees no sync status. Consider a DEBUG status line.
- `[WC] WCSession is not paired` at first launch, before the Watch was booted. Went away once both were booted and paired (but see P1).
- `IOSurfaceClientSetSurfaceNotify`, duplicate AX bundle classes, and `XPCErrors` are simulator runtime noise.

## Static findings (from the earlier review, not re-run)

These were found by reading code and were not reproduced on device in this pass.

| ID | Severity | Finding | Location | Fix |
|---|---|---|---|---|
| S1 | Medium | Temporary Rain spike widget is in the widget bundle and uncommitted. It also appears in the widget gallery. | `period-tracker-widget/PeriodWidgets.swift:163`, `period-tracker-widget/RainSpikeWidget.swift` | Remove the bundle entry and the file, or keep the spike out of the bundle |
| S2 | Low | Probe test writes to a hard-coded `/private/tmp/claude-501/...` path from another session. | `Packages/PeriodCore/Tests/PeriodCoreTests/TmpWidgetRenderProbe.swift` (untracked) | Delete it, or put it behind an opt-in flag |
| S3 | Low | Stale App Group `group.devplaceholder.period-tracker` in an unused entitlements file. The live targets use `group.vahidghanbarpour.periodtracker`. | `period-tracker-widget/PeriodWidgets.entitlements` | Delete the stale file |
| S4 | Low | Widget `loadLog()` uses `try?` and falls back to an empty log without logging. The app does log its sad paths. | `period-tracker-widget/PeriodWidgets.swift` | Log through `ObservabilityService` |
| S5 | Documentation | `README.md` describes the old widget (cycle day and next period). | `README.md` | Match `ui-spec.md` |
| S6 | Documentation | `README.md` and `docs/apps/PeriodTracker/README.md` say the Watch and widget targets are not created. They exist and build. | Both READMEs | Update status tables |
| S7 | Documentation | Handoff doc lists the App Group as `group.devplaceholder.period-tracker`. The code uses `group.vahidghanbarpour.periodtracker`. | `docs/apps/PeriodTracker/README.md` | Correct the handoff doc |

## Not covered

- iPad and Mac builds and runs.
- Lock Screen widget.
- Reduce Motion, Always-On, and lightning timing.
- Watch 41 mm fit (`ui-spec.md` open item 5).
- CloudKit sync (no iCloud account in the simulator).
- Watch-side sync receive path (W1), since its logs were not accessible.

## Suggested order

1. P1 (companion activation). It blocks iPhone↔Watch sync, which is the main sync feature.
2. X1 (widget reload after save), then re-check X2.
3. W2 and W3/W4 (Watch wording and spec drift). These need an engineer decision on which is correct.
4. P2 and P3, then the static findings S1–S7.
