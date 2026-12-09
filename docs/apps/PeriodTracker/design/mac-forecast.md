# Forecast Sky: macOS main window design spec

Status: design proposal (lead UI designer). Replaces the cycle ring as the main-window hero for Mac only. Facts come from `docs/apps/PeriodTracker/ui-spec.md` v1.3. No new data or actions.

## 1. Concept: "Forecast Sky"

The window is the weather. A full-bleed sky fills the window. The hero is a weather symbol (sun, moon, rain cloud, storm cloud) with the cycle day set in large type under it. A 28-segment strip along the bottom shows the cycle.

Rationale:
- The Weather app metaphor reads at a glance and needs no legend.
- The sky carries the state, so the text can stay short and white.
- Everything is driven by `CycleStatus` plus the local clock. Nothing new is stored.

## 2. Alternatives considered

- **B. Orbit ring.** The ring becomes a track in the sky and a sun or moon rides it at cycle progress. Rejected: it reads as a progress meter, fights the sky, and gets cramped at 300 pt. The cycle progress moves to the strip.
- **C. Forecast week.** A Weather-style row of per-day icons (sun, rain, moon, storm) for the cycle. Rejected as the hero: 28 icons are too small at 300 pt and it looks like a planner. Its idea survives as the strip, where each segment is tinted by its weather.
- **D. Card on a photo-like sky.** Text sits on a material card. Rejected: the card hides the scene, and the engineer wants the whole window to be the weather.

## 3. Day/night boundary and weather mapping

Boundary (device local clock, no location; no sunrise data is used):
- Day: 06:00:00 to 17:59:59. Night: 18:00:00 to 05:59:59. (Reconciled with iPhone spec: one boundary on every platform.)
- Sky blend: the day and night palettes interpolate across 05:30–06:30 and 18:30–19:30.
- The weather symbol switches at the boundary itself (06:00 and 18:00) with a 1.2 s crossfade.
- Known limit: a traveller's clock or a device set to a different zone moves the boundary with it. Accepted for v1.

| State | Clock | Symbol (SF Symbol) | Sky (top to bottom) | Ambient motion |
|---|---|---|---|---|
| Non-period day | day | `sun.max.fill`, gold `#FFCC00` | `#245A9C` to `#2F6FB5` | sun pulse, clouds drift |
| Non-period night | night | `moon.stars.fill`, pale `#E8ECF5` | `#0B1530` to `#1B2A52` | stars twinkle, clouds drift |
| Period day | day | `cloud.rain.fill`, cloud white, drops `#BFD9F5` | `#3A4758` to `#4A5A6E` | rain (about 140 streaks) |
| Period night | night | `cloud.bolt.rain.fill`, bolt `#FFE066` | `#141A26` to `#232C3D` | heavier rain (about 220 streaks), lightning |
| No data | either | `cloud` outline, white 60% | neutral: day `#3B4A5C` to `#4B5B6E`; night `#1C2430` to `#2A3442` | clouds drift only |

Contrast of white text (`#FFFFFF`) against the darkest sky stop in each scene, computed from sRGB luminance, not measured yet:
- `#2F6FB5`: 5.2:1 (lowest day stop)
- `#4A5A6E`: 7.0:1
- `#4B5B6E`: 7.0:1
- Night stops: above 12:1.

Period status uses `phase == Period` (days 1–5). Late cases follow the phase as given, with no alarm styling.

## 4. Layouts

Window chrome: `unifiedCompact(showsTitle: false)` toolbar. The sky runs under the transparent title bar. The title stays in the window menu and for VoiceOver. Content is centred in a column of max width 420 pt. Y values are from the top of the content area, below the 28 pt title bar.

**360 × 460 (default), values in pt**
- Weather symbol: 96, y 40–136
- "DAY" caption: 13 pt semibold, tracking 1, y 144
- Day number: 72 pt rounded bold, monospaced digits, y 158–236
- Phase name: 17 pt semibold, y 240
- Next-period line: 15 pt, y 266
- Strip: 280 wide, 12 high, y 326
- Primary button: 240 wide, 44 high, y 352
- Undo button: 28 high, y 402
- Disclaimer: caption2 (11 pt), y 438–450, one line
- Error pill: overlays the top, y 32. It does not move the layout.

**300 × 400 (minimum), values in pt**
- Weather symbol: 64
- Day number: 56 pt
- Strip: 240 wide
- Primary button: 220 wide, 44 high
- Disclaimer: may wrap to two lines (about 26 pt)
- Gaps shrink to 6–12 pt. The sum fits in 400 pt at the default text size.
- Rule: the symbol shrinks first (to 56 minimum), then the day number (minimum scale 0.6).

**560 × 720 (large)**
- Weather symbol: 168
- Day number: 120 pt
- Phase name: 24 pt
- Strip: 420 wide, 16 high
- Primary button: 260 wide, 48 high
- Column max 420 pt. The sky, clouds, stars and rain scale with the window, so they fill it. Text and controls do not stretch.

Resizing: `windowResizability(.contentMinSize)`. Minimum content 300 × 400.

## 5. Element stack (top to bottom)

| # | Element | Size and font | Colour | Notes |
|---|---|---|---|---|
| 1 | Sky scene | full window | day/night/weather palette | decorative, hidden from VoiceOver |
| 2 | Weather symbol | see §4, SF Symbol, hierarchical or palette | per §3 | decorative, hidden |
| 3 | "DAY" caption | 13 pt semibold | white | part of hero label |
| 4 | Day number | 72 pt rounded bold, monospaced digits | white | `contentTransition(.numericText())` |
| 5 | Phase name | 17 pt semibold | white | e.g. Follicular, Fertile window |
| 6 | Next-period line | 15 pt, headline weight | white | exact wording in §7 |
| 7 | Cycle strip | 28 segments | see below | tooltips, hidden from VoiceOver |
| 8 | Primary button | `Period started today`, 15 pt semibold | fill white, label `#1B2A52` (about 13:1) | default action (Return) |
| 9 | Undo button | `Undo last entry`, 13 pt | label white, stroke white 60%, `glass` style on macOS 26 allowed | Tab stop 2 |
| 10 | Disclaimer | caption2, `Estimates only. Not for contraception or medical decisions.` | white | never truncated |
| 11 | Error pill | 12 pt semibold, red fill `#B3261E` (6.6:1 with white) | white | top overlay, shown on error |

Cycle strip segments, 28 total, one per cycle day (`cycleLength` days; if the cycle is shorter or longer, the strip uses `cycleLength` segments):
- Elapsed days (1 to min(cycleDay, cycleLength)): solid white.
- Period days 1–5: solid `#BFD9F5`.
- Future days: 1 pt white outline, no fill (non-text contrast about 5:1).
- Today: 2 pt white halo around the segment.
- No data: strip is hidden.

Hero accessibility label: `Day N, <phase>. <weather word>. Next period ...`, where the weather word is Sunny, Clear night, Rain, Thunderstorm, or Cloudy.

## 6. Animations

Triggers, duration, curve, and Reduce Motion (RM) fallback:

| ID | What | Trigger | Duration and curve | RM fallback |
|---|---|---|---|---|
| A1 | Sky palette blend | clock (minute timeline) | continuous within 05:30–06:30 and 18:30–19:30 | set instantly, no blend |
| A2 | Sky palette change | weather change (logging, undo) | 1.2 s easeInOut | 0.25 s opacity crossfade |
| A3 | Weather symbol replace | weather change | `.symbolEffect(.replace.offUp)` 0.6 s | 0.25 s opacity |
| A4 | Rain | always in period scenes | `Canvas` at display rate, 120 fps on ProMotion and 60 fps otherwise (`TimelineView(.animation(paused:))`); streaks fall 500–800 pt/s | 40 static streaks, no motion |
| A5 | Lightning | period night only | `keyframeAnimator`: flash to white 35% in 60 ms, back out over 120 ms, second flash 50 ms later at 20%; random gap 6–14 s; max 2 flashes per second | none. Sky stays dim. Also off with Increase Contrast |
| A6 | Cloud drift | all scenes | 3 layers, 60–100 s linear loop, 0.5–2 pt/s | static |
| A7 | Stars twinkle | non-period night | opacity 0.3–0.9, 4–7 s, ease in-out, 40 stars | static |
| A8 | Sun pulse | non-period day | `.symbolEffect(.pulse)` continuous | off |
| A9 | Day number count | day value changes | `.numericText()` 0.35 s | instant |
| A10 | Logged feedback | Return or click on primary | `.symbolEffect(.bounce)` on the symbol, 0.4 s; strip new segment fills 0.5 s easeOut | no bounce; the 0.25 s crossfade of A2 still shows |
| A11 | Undo feedback | undo | strip segment retracts 0.5 s easeIn; sky per A2 | same as A2 |
| A12 | Error pill | error set or cleared | slides down from top, 0.25 s easeOut, plus opacity | opacity only, 0.15 s |
| A13 | Hover | pointer enters button | fill brightness +8%, 0.15 s | same (colour, not motion) |

Pause rules:
- All ambient motion (A4–A8, the lightning timer) pauses when the window is inactive (`controlActiveState` not `.key`), occluded, or minimised. Pausing uses `paused:` on `TimelineView`, and the lightning timer is cancelled.
- Motion resumes on becoming active. Frame times do not catch up.

## 7. States

| State | Hero | Weather | Next-period line | Controls |
|---|---|---|---|---|
| Empty (no file or no logs) | "No period logged yet" in place of the number, `Tap below on the first day of your period.` as body | neutral cloud | none | primary enabled; undo disabled; strip hidden |
| Logged, on-cycle | Day N, phase | per §3 | `Next period in N days` / `Next period in 1 day` | primary enabled; undo enabled |
| Logged today | as above | as above | as above | primary disabled, title `Logged today` with checkmark |
| Period expected today | as above | as above | `Period expected today` | as above |
| Late | Day stays at last value; strip fully filled | by phase, no alarm | `Period N days late` (use the existing presentation rule; do not reword) | as above |
| Save error | as above | as above | as above | error pill `Could not save. Try again.`; in-memory change kept |
| Corrupt file | as empty | neutral | none | error pill `Could not read saved data.`; file not overwritten until a log or undo |

Wording and rules are the existing ones. Both the app and the widget use the same next-period presentation rule.

## 8. Keyboard, pointer and menu

Keyboard:
- Return logs today (`.keyboardShortcut(.defaultAction)` on the primary button). When the primary is disabled, Return does nothing. No system beep.
- Space activates the focused button.
- Tab order: primary, then undo. The strip and the sky are not focusable.
- Focus ring: the system ring on both buttons. The primary sits on a white fill, so the ring is visible on the sky.
- Undo: Command-Z (menu command, below). No confirmation.

Pointer:
- Hover: fill +8% on primary, +20% fill on undo (0.15 s).
- Strip segments show a tooltip (`.help`): `Day N · <phase>`. No other tooltips.
- Cursor is the default arrow.

Menu:
- Edit menu, replacing the undo-redo group: `Undo Last Entry` with Command-Z. Disabled when the log is empty. The same action as the undo button.
- No redo item (no redo in v1).
- Menu title and enablement update when the log changes.

## 9. Accessibility

- Hero is one element: `Day N, <phase>. <weather word>. <next-period line>`. The sky, symbol and strip are hidden.
- Buttons have text labels. Disabled `Logged today` also says "Logged today" by name, so the state is not colour-only.
- Logging and undo post an announcement: `Period start logged for today.` / `Last entry removed.`
- Reduce Motion: all A-items use the fallbacks in §6. Sun, stars and rain are static frames.
- Increase Contrast: the sky scrim behind text rises from 0% to 35% black. Clouds and stars drop to 0%. Lightning is off. Strip outlines go to 2 pt.
- Reduce Transparency: the `glass` undo style falls back to a solid stroke. The sky is opaque (no material).
- Dynamic Type: body text uses system text styles and wraps. Symbol and day number take the layout rules in §4. At accessibility sizes, the strip (decorative) is hidden and the day number uses the 0.6 minimum scale. Nothing scrolls. If the stack still does not fit, the disclaimer shrinks first.
- Lightning is limited to 2 flashes per second and 35% luminance change (photosensitivity).
- Colour is never the only signal: weather is also spoken and shown as the symbol shape.

## 10. SwiftUI API notes (macOS 26)

- `MeshGradient` (macOS 15) optional for the day and night blend. Plain `LinearGradient` pairs with an opacity crossfade are enough.
- `Canvas` for rain and stars, driven by `TimelineView(.animation(paused:))`.
- `TimelineView(.periodic(from:by: 60))` for the minute clock (A1).
- `keyframeAnimator` for lightning (A5). Not `PhaseAnimator`, which is for looping phases.
- `.contentTransition(.symbolEffect(.replace.offUp))` for A3; `.symbolEffect(.bounce, value:)` for A10; `.symbolEffect(.pulse)` for A8.
- `.contentTransition(.numericText())` for A9.
- Environment: `\.accessibilityReduceMotion`, `\.colorSchemeContrast`, `\.accessibilityReduceTransparency`, `\.controlActiveState`, `\.dynamicTypeSize`.
- Window: `defaultSize(width: 360, height: 460)`, `windowResizability(.contentMinSize)`, `windowToolbarStyle(.unifiedCompact(showsTitle: false))`, content `frame(minWidth: 300, minHeight: 400)`.
- Commands: `CommandGroup(replacing: .undoRedo)` with the undo button; disabled via the model's `canUndo`.
- Buttons: `.keyboardShortcut(.defaultAction)` on primary. `.help` on strip segments.
- No Lottie, no third-party packages, no scroll views.

## 11. Shared vs Mac-specific

Shared (PeriodCore, Foundation only, unit-tested):
- A pure mapping from `(CycleStatus?, Date, Calendar)` to a `ForecastState`: weather kind (sun, moon, rain, storm, neutral), day or night, blend factor, strip segment kinds, next-period text.
- Next-period wording (unchanged), disclaimer text, error strings.
- Existing `CycleStatus`, view model, repository and undo.

Mac-specific (macOS target only):
- Sky scene, Canvas rain and stars, lightning, cloud layers.
- Window sizing, toolbar style, Edit menu command, hover, focus and Return.
- The Watch, iPhone and iPad screens keep the ring for now. This spec does not change them.

## 12. Acceptance criteria

1. Period day (phase `Period`, local 06:00–17:59) shows `cloud.rain.fill` and the rain scene. Period night (18:00–05:59) shows the storm symbol with lightning. Both are unit-tested through the mapping function.
2. Non-period day shows the sun and non-period night shows the moon. Empty and corrupt states show the neutral cloud and no precipitation.
3. At 300 × 400 and default text size, every element is fully visible with no clipping or scroll. At 360 × 460 and 560 × 720 the layout matches §4, and the content column is no wider than 420 pt.
4. Return logs today exactly once when enabled and does nothing when disabled. Command-Z undoes the last entry with no dialog and is disabled when the log is empty.
5. Tab moves focus from primary to undo and back. Both show a visible focus ring over the sky.
6. With Reduce Motion on, no sky, rain, star, cloud or symbol motion runs, and lightning never flashes. Crossfades are 0.25 s or less.
7. With the window inactive, the rain and ambient timelines do not tick (verified by a frame counter or Instruments).
8. Text contrast is at least 4.5:1 against the sky stop beneath it in every scene at default and Increase Contrast settings. Verified with Accessibility Inspector on each scene.
