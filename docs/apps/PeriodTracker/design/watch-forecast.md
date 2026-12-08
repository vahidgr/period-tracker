# Apple Watch weather screen: design spec (draft for engineer review)

Scope: Apple Watch app only (`CycleSummaryView` on watchOS). Data and actions are unchanged: `CycleStatus` (cycleDay, phase, cycleLength, daysUntilNextPeriod, nextPeriodStart; nil when nothing logged), "Period started today", "Undo last entry". No confirmation on undo. Nothing scrolls within a page.

## 1. Concept

**Concept name: Forecast Sky.** Page 1 is a full-bleed sky. The sky, a celestial or precipitation hero, and a weather word show the cycle state, so the watch reads like the Weather app's current conditions.

Why it wins: the metaphor carries the mood without a ring or numbers. A glance reads "Sunny" or "Rain" before the user parses any text. The sky is the only hero, so the text sits on a dark, consistent field.

Alternatives considered:
- **B. Sky Arc.** A sun/moon marker rides an arc whose position is cycle progress. Rejected: an arc reads as time of day, so it confuses the cycle with the clock.
- **C. Weather Card.** A static card with SF Symbols (`sun.max.fill`, `moon.stars.fill`, `cloud.rain.fill`, `cloud.bolt.rain.fill`) and symbol effects. Lowest risk and battery cost. Kept as the fallback if the Canvas scene misses frame budget on a 41 mm device.
- **D. Radar Sweep.** A rotating precipitation radar. Rejected: motion with no meaning, and it competes with the text.

## 2. Day/night boundary and weather mapping

Boundary (device local clock, no location): **day 06:00–17:59, night 18:00–05:59.** A fixed split is used because the app has no location or sunrise data. The boundary is re-evaluated every minute by `TimelineView(.everyMinute)`.

Period = `phase == .menstrual` (cycle days 1–5 per the cycle math).

| State | Condition word | Hero | Sky (top → bottom) |
|---|---|---|---|
| Non-period day (follicular, fertile, luteal) | Sunny | Sun, rays | #2A6FC0 → #1B4F92 |
| Non-period night | Clear | Calm moon, stars | #1C2A5C → #070B1C |
| Period day | Rain | Cloud and drizzle | #3B4A5E → #1E2A3A |
| Period night | Thunderstorm | Cloud, rain, bolt | #2B2440 → #100C1C |
| No data (`CycleStatus` nil) | No period logged yet | Outline cloud, no precipitation | #3A3A3E → #161618 |

Colours: sun core #FFD25A; moon #E9EEF9; rain streaks #9CC3EA at 70%; bolt #FFE680. Action accent is Rose from the iPhone spec, `#B3264F` for the prominent button fill (white label contrast 6.6:1).

Contrast: white text on each top stop is ≥ 5:1 (sunny 5.1, rain 9.1, night 14, storm >14). Text sits in the upper and middle sky. Increase Contrast darkens every stop by about 15% and raises particle opacity to 100%.

## 3. Page structure and paging

- **Page 1 (weather):** the primary page. Default on launch. No actions.
- **Page 2 (log):** "Period started today" and "Undo last entry", stacked.
- **Paging style:** vertical. `TabView` with `.tabViewStyle(.verticalPage)` (watchOS 10+). Reason: a horizontal `TabView` fights the watchOS left-edge swipe-back gesture in navigation, and the page dots sit on the right edge without covering content. Content keeps a 14 pt inset on the right to clear the dots. Digital Crown not used.

## 4. Layouts

Content box: 176 × 215 pt (41 mm) and 198 × 242 pt (45 mm). Insets: 12 pt top, 14 pt sides, 6 pt bottom. Stack is centred and uses `VStack(spacing:)` as shown per row.

**Page 1, 41 mm (content width 148 pt):**
1. Hero Canvas, 72 × 72 pt (top margin 12 pt).
2. Spacer 4 pt.
3. Condition word, 20 pt, rounded semibold, one line.
4. Spacer 2 pt.
5. Subline, "Day 3 of 28 · Period" or "Day 3 of 28 · Follicular", 13 pt semibold, 85% white.
6. Spacer 6 pt.
7. Next-period line, 13 pt regular, 2 lines max.
8. Spacer 6 pt.
9. Disclaimer, 11 pt, 75% white, 2 lines.

Total ≈ 200 pt with the 12 pt top margin. Sky fills the whole page.

**Page 1, 45 mm (content width 170 pt):** hero 88 × 88 pt, condition 22 pt, subline 14 pt, next-period 14 pt, disclaimer 11 pt. Spacings as above, +2 pt each.

**Page 2, both sizes:** caption "Cycle log" (13 pt, 85% white) at top; two stacked full-width buttons, minimum height 44 pt (41 mm) and 48 pt (45 mm), 8 pt gap. Save error line (red, 13 pt) below the buttons when shown.

**Empty / no data (page 1):** the hero is an outline cloud; headline "No period logged yet"; body "Swipe up, then tap Period started today." (copy change from the iPhone "Tap below", needs engineer approval). Disclaimer stays.

## 5. Element stack, sizes, fonts, colours (page 1)

| Element | Font | Colour | Min tap/size |
|---|---|---|---|
| Hero Canvas | n/a | per table §2 | 72 pt (41) / 88 pt (45) |
| Condition word | `.title3`, rounded, semibold (20/22 pt) | white 100% | one line, `minimumScaleFactor(0.7)` |
| Subline | footnote, semibold | white 85% | one line |
| Next-period line | footnote | white 85% | 2 lines |
| Load error (corrupt file) | footnote | system red (#FF453A) | replaces next-period line |
| Disclaimer | `.caption2` | white 75% | 2 lines |

Page 2: "Period started today" button fill #B3264F, label white 100%. "Logged today" disabled: fill #3A3A3C, label #C7C7CC. "Undo last entry" bordered, stroke white 50%, label white 100%. Disabled undo: label 40% white.

## 6. Animations

| Element | Trigger | Duration and curve | Reduce Motion fallback |
|---|---|---|---|
| Sky gradient | state change (condition) | 0.8 s `.easeInOut` crossfade | 0.2 s opacity crossfade |
| Sun pulse | always (day) | `PhaseAnimator` [1.0, 1.05], 4 s `.easeInOut`, repeats | static |
| Sun rays | always (day) | one revolution per 60 s, `.linear`, from `TimelineView` date | static |
| Moon drift | always (night) | ±2 pt, 8 s `.easeInOut`, repeats | static |
| Stars twinkle | always (night) | opacity 0.4 ↔ 1.0, 2.5 s, staggered per star | static at 70% |
| Rain | period | streaks fall one screen height per 0.9 s, `TimelineView(.animation(minimumInterval: 1/24))` | static streaks at 40% |
| Lightning flash | storm, every 8 s (from `timeline.date` modulo 8) | 120 ms up to 20% white over sky, 180 ms down, behind text | no flash; bolt glyph stays |
| Log transition | "Period started today" succeeds | cloud fades in 0.6 s, rain density ramps 0 → full over 1.2 s, `.easeIn` | instant condition crossfade 0.2 s |
| Day number | cycle day changes | `.contentTransition(.numericText())`, 0.3 s | no transition |
| Log button icon | logRevision changes | `.symbolEffect(.bounce, value: logRevision)` | system default (set by OS) |
| Undo button icon | undoRevision changes | `.symbolEffect(.bounce, value: undoRevision)` | same |

Random particle positions use a seeded generator, so frames are stable across redraws. Canvas draws ≤ 40 primitives per frame on 41 mm.

## 7. Always-on display (`isLuminanceReduced`)

- Background pure black (#000). Sky gradient, stars, rain, lightning: removed.
- Hero is one monochrome white glyph at 100%: sun outline, moon outline, cloud with bolt for storm, outline cloud for no data.
- `TimelineView(.animation(paused: isLuminanceReduced))`; minute timer keeps running for the day/night check at low cost.
- Text unchanged in content and size; no shadows. Page 2 is not interactive in AOD.
- Readability: all text stays ≥ 4.5:1 on black (white at 75% on black is ≈ 10:1).

## 8. States

| State | Page 1 | Page 2 |
|---|---|---|
| Empty (`CycleStatus` nil, file missing) | No-data hero, copy above, sky neutral | Undo disabled; log enabled |
| Logged, on-cycle | Mapped condition, subline, next-period line | Both enabled |
| Logged today | Same as logged; subline "Day 1 · Period" | "Logged today" disabled |
| Late (`daysUntilNextPeriod < 0`) | Condition from `phase` (no alarm styling); next-period line "Period N days late" | Both enabled |
| Save error | Unchanged; in-memory state kept | Red line "Could not save. Try again." under buttons |
| Corrupt file | Empty state; red line "Could not read saved data." in next-period slot | Undo disabled |

## 9. Haptics

- Log succeeds: `.sensoryFeedback(.success, trigger: logRevision)`.
- Undo succeeds: `.sensoryFeedback(.impact(weight: .light), trigger: undoRevision)`.
- Save fails: `.sensoryFeedback(.error, trigger: saveErrorRevision)`.
- Triggers are counters, so repeated taps fire each time. No haptic in AOD or on page-load.

## 10. Accessibility

- Page 1: `.accessibilityElement(children: .ignore)` on the hero; label e.g. "Rain, period, day 3 of 28. Next period in 16 days." Canvas hidden from VoiceOver; the condition word is also read.
- Disclaimer is its own element.
- Page 2 buttons: labels exactly "Period started today", "Logged today" (disabled), "Undo last entry" (hint: "Removes the most recent start").
- Condition is text, never colour alone.
- Reduce Motion: §6 fallbacks; no lightning flash.
- Increase Contrast: stops darkened 15%, particles at 100%, secondary text to 100%.
- Dynamic Type: text wraps; hero shrinks to 48 pt at accessibility sizes; the page must still fit without scrolling. Clamp to `.accessibility1` on the subline if a fit check fails.
- Tap targets ≥ 44 pt on both sizes.

## 11. SwiftUI API notes

- Root: `TabView { page1; page2 }.tabViewStyle(.verticalPage)`.
- Hero: `TimelineView(.animation(minimumInterval: 1.0/24, paused: isLuminanceReduced)) { ctx in Canvas { … } }`.
- Sun pulse: `PhaseAnimator([1.0, 1.05]) { … } animation: { _ in .easeInOut(duration: 2) }`.
- Symbols: `.symbolEffect(.bounce, value:)`; `.symbolEffect(.variableColor.iterative)` only for the storm bolt, off under Reduce Motion.
- Sky: `LinearGradient` (cheap). `MeshGradient` is optional for the storm only, watchOS 11+, not required.
- Animations: `.animation(.smooth(duration: 0.8), value: condition)`; Reduce Motion checked via `@Environment(\.accessibilityReduceMotion)`.
- Environment: `\.isLuminanceReduced`, `\.dynamicTypeSize`, `\.colorSchemeContrast`.
- Haptics: `.sensoryFeedback(_:trigger:)` (watchOS 10+; confirm the watchOS target in Xcode).
- Layout fallback: `ViewThatFits` for the next-period line; never a `ScrollView`.
- Minute refresh: `TimelineView(.everyMinute)` for the day/night check; cycle-day roll-over at midnight.

## 12. Shared vs watch-specific

Shared (PeriodCore, unchanged or pure):
- `CycleStatus`, cycle math, phase enum.
- Next-period wording (the four strings and `1 day` singular).
- Disclaimer string (watch copy below).
- Log and undo model calls, storage file `period-log.json` (the Watch file stays separate in v1).
- **Proposed new pure function** `WeatherCondition(status:, isDay:)` in PeriodCore presentation, so the §2 mapping is unit-tested on every platform. Not a new feature or data.

Watch-specific:
- Canvas scene, particles, lightning, sky gradients, paging `TabView`, AOD handling, haptics, `TimelineView` scheduling.
- Shortened disclaimer on the watch only if the engineer picks Open item 5 (see below).

Disclaimer, exact watch wording (the iPhone text is the same; the watch keeps it unchanged): **"Estimates only. Not for contraception or medical decisions."** It appears on page 1 and keeps its meaning.

## 13. Acceptance criteria

1. **Mapping:** `WeatherCondition` returns Rain for `menstrual` at 06:00–17:59, Thunderstorm for `menstrual` at 18:00–05:59, Sunny and Clear for other phases at the same times, and No data for nil. Unit test per row.
2. **Boundary:** at 17:59 the page shows day; at 18:00 it shows night within 60 s, without relaunch. At 05:59 → 06:00 it changes to day.
3. **Paging:** page 1 is the launch page; a vertical swipe up reveals page 2 with exactly two buttons; no horizontal paging; swipe down returns to page 1.
4. **Log:** tapping "Period started today" on page 2 creates exactly one start for today, plays `.success` once, and page 1 shows Rain or Thunderstorm within 1.2 s. A second tap is disabled ("Logged today").
5. **Undo:** disabled when the log is empty; enabled after a log; a single tap removes the most recent start with no confirmation, plays `.impact(light)`, and persists.
6. **AOD:** with `isLuminanceReduced` true the background is #000, no Canvas particles or lightning are drawn, the timeline is paused, and the condition word and disclaimer are still visible at ≥ 4.5:1 contrast.
7. **Reduce Motion:** with Reduce Motion on, no sky motion, rain, rays, or lightning flash runs; condition changes crossfade in ≤ 0.2 s.
8. **Fit:** at 41 mm (176 × 215 pt) and 45 mm (198 × 242 pt), at default Dynamic Type both pages fit without scrolling; all tap targets ≥ 44 pt; disclaimer fully visible; checked on watch simulator through Xcode MCP.

## 14. Open items for the engineer

1. Confirm Concept A (Forecast Sky) or fall back to C (Weather Card).
2. Confirm 06:00/18:00 day/night split (fixed, no location).
3. Approve the copy change "Swipe up, then tap Period started today" for the no-data state.
4. Approve the shared pure function `WeatherCondition` in PeriodCore.
5. Confirm the watchOS deployment target supports `.sensoryFeedback` and `.verticalPage` (watchOS 10+).
