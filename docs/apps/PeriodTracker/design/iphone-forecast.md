# Weather-style main screen: iPhone and iPad (design spec)

Status: design proposal. Repo files are unchanged. Source facts: `docs/apps/PeriodTracker/ui-spec.md` v1.3. Scope: iPhone and iPad main screen only (Mac, Watch, widget untouched).

## 1. Concept: "Forecast"

The screen reads like the Weather app's current-conditions page:

- Hero glyph: one SF Symbol that IS the weather (sun, moon, rain cloud, storm cloud). It is the only large animated object.
- Big numeral: the cycle day, in the slot where Weather shows temperature.
- Condition word: the cycle phase (Period, Follicular, Fertile window, Luteal), in the slot where Weather shows "Sunny".
- Forecast line: the next-period sentence, in the slot where Weather shows "H:24 L:15".
- Full-bleed sky behind everything, with the weather motion (rain, stars, lightning, drift).

Why: the metaphor is readable in under a second, every element has a Weather analogue, and no new data is needed. The ring is dropped (the engineer allows it); a ring would compete with the weather as a second progress metaphor.

## 2. Alternatives considered

| Concept | Idea | Why not chosen |
|---|---|---|
| B. Sky Arc | Sun or moon travels a dial arc across the top; cycle day is a position on the arc. | Implies time-of-day progress and needs a second progress readout; the arc is hard to read at 402 pt wide next to the numeral. Kept as a possible Phase 2 accent. |
| C. Storm Field | Full-screen Canvas particles, no hero symbol, words only. | Most atmospheric, but the mapping is weak, legibility is lower, and the motion cost is highest with no clear focal point. |
| D. Corona Ring | Keep the cycle ring as a sun corona around the glyph. | Keeps iteration-1 art, but two progress metaphors compete. Rejected. |

## 3. Day and night boundary

- Source: device local clock (`Calendar.current`). Day = 06:00 to 17:59:59. Night = 18:00 to 05:59:59.
- No location, no sunrise API, no new data. The boundary is fixed and stated here so the engineer can change the two hours.
- Symbol swap at exactly 06:00 and 18:00 (`.contentTransition(.symbolEffect(.replace...))`).
- Sky blend: 60 minutes centred on each boundary (05:30 to 06:30 and 17:30 to 18:30). The blend is a linear mix of day and night palettes, recomputed on each minute tick.
- Time zone or clock changes take effect on the next minute tick.

## 4. Weather mapping (per state)

Fixed RGB. Identical in light and dark appearance (the scene ignores the system scheme; see section 8).

| State | Symbol (SF) | Sky top to bottom (fixed RGB) | Glyph colours | Precipitation | Lightning | VoiceOver condition | Button tint / label |
|---|---|---|---|---|---|---|---|
| Non-period day | `sun.max.fill` | `#1E5FA8` to `#4C92D0` | sun `#FFD66B` | none | no | Sunny | `#FFC24A` / `#141414` |
| Non-period night | `moon.stars.fill` | `#070B1F` to `#1B2550` | moon `#E8E4D0`, stars white | none (stars twinkle) | no | Clear night | `#B9C4FF` / `#0B1030` |
| Period day | `cloud.rain.fill` | `#3A4558` to `#5B6B82` | cloud `#DDE6F2`, drops `#BFD7F2` | rain, light (about 60 streaks) | no | Rain | `#A9CBEA` / `#0D1A26` |
| Period night | `cloud.bolt.rain.fill` | `#0B0A14` to `#2A1F3D` | cloud `#C9C3E0`, bolt `#FFD84D` | rain, heavy (about 120 streaks) | yes, every 6 to 14 s | Thunderstorm | `#FFD84D` / `#1A1400` |
| No data | `cloud.fill` | day `#3B4250` to `#5A6272`; night `#15181F` to `#2B303B` | cloud `#C9CED8` | none | no | No data | `#C9CED8` / `#111318` |

- Period = `CycleStatus.phase == .menstrual`.
- Late (`daysUntilNextPeriod < 0`) shows a red sky, which replaces the original "keep the phase weather" rule. Governed by `ui-spec.md`: day `Red sky`, night `Red sky at night`.
- Logged today: the weather of the resulting state (a period day becomes Rain straight after logging).
- Condition word shown on screen is the phase name (not the weather word); the weather word is for VoiceOver only.

## 5. Layouts at reference sizes

Safe areas are respected for layout; the sky ignores safe areas. Nothing scrolls. All stacks are vertically centred in the safe area with a flexible spacer above the glyph and between the forecast line and the buttons.

| Device (pt) | Layout | Glyph | Numeral | Spacing | Button width |
|---|---|---|---|---|---|
| iPhone 17 portrait 402 x 874 | single column | 120 | 112 | 16 | 320 max |
| iPhone 17 landscape 874 x 402 | two columns: left (glyph, DAY, numeral, phase); right (forecast, buttons, disclaimer) | 96 | 96 | 12 | 300 max |
| iPad 1024 x 1366 | single column, content max width 520, centred | 180 | 150 | 24 | 360 max |
| iPad split 507 x 1366 | single column, same as iPhone portrait | 140 | 128 | 20 | 320 max |
| iPhone SE 375 x 667 | single column, compact tier | 92 | 96 | 10 | 300 max |

Height check, SE portrait: glyph 92, spacing 10, caption 18, numeral 96, phase 26, forecast 26, spacing 10, primary 50, spacing 8, undo 44, spacing 10, error 36 (only when shown), disclaimer 14. Total about 404 pt plus spacers; fits 667 with the safe area.

Compact tier: used when the available height is under 700 pt (SE, iPhone landscape uses its own two-column layout).

## 6. Element stack (portrait; landscape and iPad use the sizes in section 5)

| # | Element | Font | Colour (fixed) | Notes |
|---|---|---|---|---|
| 1 | Hero glyph | SF Symbol, `.font(.system(size: glyphSize, weight: .regular))`, palette rendering | per section 4 | Decorative for VoiceOver; the hero group carries the label. |
| 2 | Caption `DAY` | `.subheadline`, semibold, tracking 1.5, uppercase | white 85% | Hidden in the no-data state. |
| 3 | Numeral (cycle day) | `.system(size: numeralSize, weight: .thin, design: .rounded)`, `.monospacedDigit()` | white 100% | No-data state shows `–`. Size does not scale above xxxLarge (see section 9). |
| 4 | Condition word (phase) | `.title2`, semibold | white 100% | Hidden in the no-data state. |
| 5 | Forecast line | `.title3`, semibold, 1 line, `minimumScaleFactor(0.8)` | white 100% | Wording exactly as v1 (`Next period in N days`, `Next period in 1 day`, `Period expected today`, `Period N days late`). Shown only with data. |
| 6 | No-data message | `.headline` title; `.body` text | white 100% | Title `No period logged yet`; body `Tap below on the first day of your period.` |
| 7 | Primary button | `.glassProminent`, tint per section 4, `.title3` semibold (17 pt base), 50 pt high, capsule | label per section 4 | Title `Period started today`; disabled and retitled `Logged today` when today is logged. |
| 8 | Secondary button | `.glass`, 17 pt regular, 44 pt high | white 100% | `Undo last entry`; disabled when the log is empty. |
| 9 | Error capsule | `.footnote` semibold | white 100% on `#B3261E` | Shown only on load or save failure. Text `Could not read saved data.` or `Could not save. Try again.` Leading `exclamationmark.triangle.fill`. |
| 10 | Disclaimer | `.caption2` (11 pt base) | white 85% on scrim | `Estimates only. Not for contraception or medical decisions.` |

Scrim: a vertical linear gradient, clear at 55% height to black at the bottom edge, opacity 0.28 (0.45 with Increase Contrast). It sits under the buttons and disclaimer only.

Contrast (WCAG, computed from sRGB luminance; verify with Accessibility Inspector):
- White on `#1E5FA8` (sky top): about 6.5:1.
- White on `#4C92D0` under the 0.28 scrim: about 6.7:1.
- White on `#5B6B82` (period day): about 5.4:1.
- White on `#B3261E` (error capsule): about 6.6:1.
- Dark button labels on tints: above 10:1.
- Night and storm sky bases are near-black (above 15:1).

Accent: the accent is the glyph and the button tint only. Text is always white, so no text colour depends on the accent.

## 7. Animations

| # | Element | Trigger | Duration and curve | Reduce Motion fallback |
|---|---|---|---|---|
| A1 | Sky blend (day to night) | minute tick inside the 05:30 to 06:30 and 17:30 to 18:30 windows | continuous, recomputed per minute, no easing needed | Same (time-based, not motion). |
| A2 | Scene palette change (weather change, e.g. after logging) | state change | 1.2 s `easeInOut` on gradient stops | Instant change. |
| A3 | Glyph symbol change | state change or 06:00/18:00 | `.symbolEffect(.replace.magic(fallback: .downUp.byLayer))`, about 0.6 s | `.replace` with a 0.2 s opacity cross-fade. |
| A4 | Rain | period state active | Canvas, 30 fps max (`TimelineView(.animation(minimumInterval: 1/30))`). Fall speed 900 pt/s (iPad 1100). Intensity ramps 0 to 1 over 1.5 s (`easeIn`) when rain starts. | No rain (static cloud only). |
| A5 | Lightning (period night) | random timer 6 to 14 s, `.task(id: palette)` | `KeyframeAnimator`: opacity 0 at 0 s, 0.55 at 0.06 s, 0.10 at 0.12 s, 0.50 at 0.18 s, 0 at 0.50 s. Overlay colour `#CBB8FF`. Bolt symbol flashes with the overlay. | No flash, ever. Lightning is off in the static scene. |
| A6 | Sun | non-period day | `.symbolEffect(.pulse, options: .repeating.speed(0.5))` (about 4 s cycle) | Off. |
| A7 | Stars | non-period night and period night | Canvas, each star alpha sine 3 to 5 s, amplitude 0.3 | Stars static at 0.7 alpha. |
| A8 | Cloud drift | rain and no-data states | horizontal sine, plus or minus 6 pt over 9 s | Off. |
| A9 | Numeral | cycle day change | `.contentTransition(.numericText(value:))`, 0.35 s | Opacity only, 0.2 s. |
| A10 | Forecast line and phase | value change | `.transition(.opacity)`, 0.3 s | Same (no motion). |
| A11 | Error capsule | appears or disappears | `.transition(.move(edge: .bottom).combined(with: .opacity))`, 0.25 s | Opacity only, 0.2 s. |
| A12 | Launch | first appearance | scene fades from black, 0.4 s `easeOut` | Instant. |
| A13 | Log save | successful save | `.sensoryFeedback(.success, trigger:)`; button uses the system glass press | Haptic kept; motion as above. |

Power: A4 halves particle count in Low Power Mode. A5 stops in Low Power Mode. Both pause when `scenePhase != .active`.

## 8. States

| State | Scene | Hero | Forecast line | Buttons | Error |
|---|---|---|---|---|---|
| Empty (no file or empty log) | no data | cloud glyph, `–`, no caption or phase | hidden; no-data message shown | primary enabled; undo disabled | none |
| Logged, non-period day or night | sun or moon per time | glyph, `DAY`, cycle day, phase | next-period wording | both enabled (undo enabled) | none |
| Logged today | per resulting phase | as logged | as logged | primary disabled, title `Logged today`; undo enabled | none |
| Late | per phase (no alarm style) | numeral continues from `cycleDay` | `Period N days late` | both per log state | none |
| Save error | per in-memory state | in-memory value | as in-memory | enabled | capsule `Could not save. Try again.` |
| Corrupt file | no data | cloud glyph | hidden | primary enabled; undo disabled | capsule `Could not read saved data.`; file not overwritten until the user logs or undoes |

Colour scheme: the scene is identical in light and dark. The main screen pins `.environment(\.colorScheme, .dark)` so glass and system materials resolve dark. Open item 1.

## 9. Accessibility

- VoiceOver: the hero (glyph, caption, numeral, phase, forecast) is one element: `Day 12, Luteal, Sunny. Next period in 16 days.` The glyph, scene, and stars are hidden. Buttons keep text labels.
- Weather word is in the label (`Sunny`, `Clear night`, `Rain`, `Thunderstorm`, `No data`), so state never depends on colour alone.
- Dynamic Type: caption, phase, forecast, buttons, disclaimer scale with the system (`minimumScaleFactor` 0.8 for single-line items). The numeral and glyph scale by up to 1.25x (`@ScaledMetric`), then stop; layout switches to the compact tier when the height is short. Verify at AX5 that nothing clips.
- Increase Contrast: scrim 0.45; secondary white 100%; rain and stars at 1.0 alpha (no reduction).
- Reduce Transparency: glass buttons fall back to solid tints from section 4.
- Reduce Motion: no rain, lightning, stars, drift, sun pulse, or positional transitions (section 7). Scene still changes colour and symbol, with a short fade.
- Lightning: one flash of 0.5 s at 6 to 14 s intervals (under 3 flashes per second); no flash under Reduce Motion.
- Touch targets: primary 50 pt, undo 44 pt high, full width up to the maximum.
- Keyboard and pointer (iPad): Tab order is the two buttons; Space and Return activate.
- Strings: English, in code (as v1). Localization is still open (v1 open item).

## 10. SwiftUI API notes

- Root: `ZStack { SkyView; content }` with `.ignoresSafeArea()` on the sky only.
- Sky: `TimelineView(.everyMinute)` for A1; `LinearGradient` for the palette (MeshGradient optional for the sun glow, iOS 18+). `Canvas` for rain, stars, and the lightning overlay.
- Rain: `TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !isActive || reduceMotion))`.
- Symbols: `Image(systemName:).symbolRenderingMode(.palette).foregroundStyle(...)`; `.contentTransition(.symbolEffect(.replace.magic(fallback: .downUp.byLayer)))`; `.symbolEffect(.pulse, options: .repeating.speed(0.5), isActive: !reduceMotion && state == .sun)`.
- Numeral: `Text("\(day)").contentTransition(.numericText(value: Double(day)))`.
- Lightning: `KeyframeAnimator(initialValue: 0.0, trigger: flashCount) { ... }` with `CubicKeyframe`/`LinearKeyframe` as in section 7. Trigger from `.task(id: palette)` with `Task.sleep(for: .seconds(Double.random(in: 6...14)))`, cancelled on change.
- Buttons: `.buttonStyle(.glassProminent).tint(...)`; secondary `.buttonStyle(.glass)`. Label colour via `.foregroundStyle` on the label.
- Haptics: `.sensoryFeedback(.success, trigger: savedCount)`.
- Environment: `\.accessibilityReduceMotion`, `\.colorSchemeContrast`, `\.accessibilityReduceTransparency`, `\.scenePhase`; Low Power via `ProcessInfo.processInfo.isLowPowerModeEnabled` (observe `NSProcessInfoPowerStateDidChange`).
- Layout: `ViewThatFits` for the landscape-vs-portrait choice where the size class is ambiguous; `GeometryReader` for the reference-size table; size class for iPad split.
- Minimum target: iOS 26 (per engineer). Glass APIs are iOS 26 only; no fallback needed beyond section 9.

## 11. Shared vs platform-specific

Shared (iPhone and iPad, and portable later to Mac):
- Weather mapping, day/night boundary, palettes, symbol names.
- Copy, forecast wording, disclaimer, error strings.
- All animations and their Reduce Motion fallbacks.
- The view model inputs (`CycleStatus`, log state, save or load errors).

Platform-specific:
- iPhone: section 5 rows 1, 2, 5; Dynamic Island and safe areas; Low Power check.
- iPad: larger sizes; maximum content width 520; split-view size class; pointer and keyboard focus.
- Mac, Watch: out of scope. Current ring and layout stay until a separate spec.

## 12. Acceptance criteria

1. At 06:00 and 18:00 local time, the glyph switches sun/moon (or rain/storm) and the sky blend completes within 60 minutes around the boundary; no other time changes the glyph.
2. Non-period day shows a sun; non-period night shows a moon; period day shows rain with no lightning; period night shows a thunderstorm with lightning at 6 to 14 s intervals; no data shows a cloud with no animation beyond drift.
3. Logging today changes the scene to the period weather within 1.5 s and fires one success haptic; undo reverts it. Both persist, and the button and undo states match section 8.
4. With Reduce Motion on, no rain, lightning, stars, drift, pulse, or positional transition runs, and the scene still shows the correct weather.
5. On iPhone 17 portrait, landscape, iPad 1024 x 1366, iPad split 507 x 1366, and iPhone SE, all content fits without scrolling and the disclaimer stays visible.
6. All text (white on sky, dark on button tints, white on error capsule) meets 4.5:1, verified in Accessibility Inspector in light and dark appearance, with Increase Contrast on and off.
7. VoiceOver reads the hero as one element with the weather word and the next-period wording identical to section 6 row 5; the scene is hidden.
8. At the largest accessibility Dynamic Type size, nothing clips or scrolls on iPhone SE portrait and iPhone 17 portrait; numeral and glyph stop scaling per section 9.

## 13. Open items for the engineer

1. Day/night boundary: fixed 06:00 and 18:00 (device clock), or sunrise and sunset from location (new data; not in scope).
2. Pinning the dark colour scheme on the main screen (overrides light mode).
3. Dynamic Type above xxxLarge: numeral and glyph stop scaling (proposed) or a clamp for the whole screen.
4. Phase names as the condition word (proposed) or the weather word.
5. Late: keep the phase weather (proposed) or add a storm overlay (new visual rule; v1 says no alarm styling).
