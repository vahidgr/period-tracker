# Period Tracker — UI specification

Status: v2.3 (Watch page 1 shows one day-count line, `Day N` on period days; the engineer must confirm the page layout). v2.2 (Watch shows the same weather screen as iPhone; period-only sky is widgets only; DEBUG cycle picks write the saved log so they sync; no-data landscape scene). v2.1 (adds period-only sky widgets and Watch). Status v2.0 (Forecast redesign). The screen is the weather. Replaces the v1.x cycle-ring design. The detailed per-platform designs are in [design/](design/): [iPhone and iPad](design/iphone-forecast.md), [Mac](design/mac-forecast.md), [Watch](design/watch-forecast.md). Where those files differ from this summary, this file governs; the boundary below was reconciled across all three.

Physical reference for the ForecastSky scenes: [design/forecast-sky-physics.md](design/forecast-sky-physics.md).

## Principle

One screen per platform. The screen shows the cycle as weather: where the user is in their cycle and what the next period looks like, at a glance. One tap logs a period start.

## Weather mapping (shared rule)

Implemented in `WeatherCondition` (PeriodCore), tested.

| Cycle | Day (06:00–17:59) | Night (18:00–05:59) |
|---|---|---|
| Period (`menstrual`) | Rain (`cloud.rain.fill`) | Thunderstorm with lightning (`cloud.bolt.rain.fill`) |
| Late (expected period start has passed, `daysUntilNextPeriod < 0`; takes precedence over the phase) | Red sky (`sunset.fill`) | Red sky at night (`moon.haze.fill`) |
| Any other phase | Sunny (`sun.max.fill`) | Clear night, moon (`moon.stars.fill`) |
| Nothing logged | No data (`cloud.fill`) | No data (`cloud.fill`) |

- Clock: device local time (`Calendar.current`). No location, no sunrise data.
- Hours outside 0–23 count as night.
- The boundary is fixed at 06:00 and 18:00 on every platform. The Mac design had 19:00 and the Watch design had 18:00 to 17:59; both were aligned to this rule.
- The screen re-reads the clock every minute, so the scene changes at the boundary without relaunch.
- Every weather state has a word in the label (`Sunny`, `Clear night`, `Rain`, `Thunderstorm`, `No data`). State never depends on colour alone.

## Platforms

| Surface | Platform | Layout |
|---|---|---|
| Main screen (`CycleSummaryView`) | iPhone, iPad | Single screen: hero (weather symbol, DAY, cycle day, phase · weather, next-period line), actions, error, disclaimer. |
| Main screen | Mac | Same stack in a 360×460 default window (minimum 300×400). Keyboard and menu commands, see Mac spec. |
| Main screen | Apple Watch | Weather scene for every condition (v2.2). Two vertical pages. Page 1: one day-count line (v2.3, see "Watch: sync and parity"). Page 2: the two actions. |
| Widget (`PeriodWidget`) | iPhone/iPad, Mac | Period-only sky (section "Widgets: period-only sky"). |
| Watch app (`PeriodWatchApp`) | Apple Watch | Hosts the main screen (`CycleSummaryView`). The period-only sky no longer applies to the Watch app (v2.2). |

Shared across platforms: the weather rule, the palettes, the forecast wording, the view model, the cycle math, the storage format (`period-log.json`).

Different per platform: window and paging, font sizes, glyph and numeral sizes, control sizes.

## Visual language

- Full-bleed scene (`ForecastSky`): the two-stop vertical gradient per weather (design spec palettes), with one scene layer on top in `ForecastSky/Scenes/`:
  - Sunny: a sun with bloom, god rays and lens ghosts, and reflective glints that sweep across the glass in bursts. The centre text band is capped in brightness so white text keeps contrast.
  - Rain (period day): falling drops with depth parallax. Drops that land on the glass become beads, which slide and leave fading water marks. Drops that reach the bottom edge splash: an impact crown, spray on ballistic arcs under gravity, and a short ripple.
  - Thunderstorm (period night): layered storm clouds lit from inside, heavy rain, and forked lightning. A strike has 1 to 4 return strokes, a cloud-lighting flash and an afterglow. Strikes come every 6 to 14 seconds.
  - Red sun (late, day and night): a red sun that fades in and out over the horizon, clouds backlit by the sun, and sand carried in gusts. At night the sun is a dimmer ember disc.
  - Clear night: gradient only.
  - No data (v2.2): an overcast moor. Four rolling ridges recede into valley fog, a small tarn holds the pale sky, one wind-bent tree stands on the second ridge. Soft flat overcast with no sun, no rain and no red cast. Day and night variants share the same geometry; night uses dark ground with 22 faint stars above the cloud. Chosen from three proposals (`.planning/nodata-sky/`, approval recorded in `APPROVAL.md`). Physical geometry and parameters: `.planning/nodata-sky/math-A.md`. Motion is slow drift only: fog 1.5–5 pt/s, cloud 1 pt/s, star twinkle ±15%. Reduce Motion and Always-On show the frozen frame (a flag, not exactly t = 0: every drift at its t = 0 value and the twinkle at 1).
- Red sky (late): a wine-to-ember gradient with a warm horizon glow. The day glow breathes slowly (opacity 0.30 to 0.40 over 8 s); Reduce Motion holds it at 0.35. The night scene is an oxblood-black gradient with a static glow. Palette: day top `#6B1A2E`, bottom `#C2452F`, glyph `#FFD27A`, button `#FFB27A`; night top `#12040A`, bottom `#4A0F1E`, glyph `#FFE0A8`, button `#FF9AA0`; button label `#1A0A0A`. White text is above 4.5:1 on the darkest stop.
- Text is white (scene forced to dark appearance). The primary button uses the weather's tint with its label colour.
- Palettes: fixed sRGB values per weather, from the iPhone spec section 4 (the designers chose them; the engineer delegated colour choice).

## Main screen content

1. Weather symbol (pulses on sunny scenes; replaces with a symbol transition on change; hidden from VoiceOver).
2. `DAY` caption and the cycle day numeral (hidden with no data; shows the day number with a numeric transition).
3. `<Phase> · <Weather>` line, e.g. `Luteal · Clear night`. With no data: `No period logged yet` and `Tap below on the first day of your period.`
4. Next-period line (`Next period in N days` / `Next period in 1 day` / `Period expected today` / `Period N days late`). Shown with data only.
5. Primary button `Period started today`, disabled and retitled `Logged today` once today is logged.
6. Secondary button `Undo last entry`, disabled when the log is empty. No confirmation (engineer-approved default).
7. Error capsule (only on load or save failure): `Could not read saved data.` or `Could not save. Try again.`
7a. Unreadable saved file: both log and undo are disabled, so the unreadable file is never overwritten. A `Start over` button appears under the capsule. It renames the file to `period-log.unreadable-YYYYMMDD-HHmmss.json` in the same folder (a `-2`, `-3` suffix if the name is taken), starts with an empty log, and syncs. Nothing is deleted. Engineer confirmation pending: the button copy, and whether sync after Start over may restore data from CloudKit or the Watch.
8. Disclaimer: `Estimates only. Not for contraception or medical decisions.`

On Watch, page 1 shows only the day-count line (v2.3, see "Watch: sync and parity"); the buttons are on page 2.

## Widgets: period-only sky (v2.1, widgets only from v2.2)

Applies to the Home Screen and Lock Screen widget (`PeriodWidgets`). The iPhone, iPad, Mac main screen and the Apple Watch app (main screen, see Platforms) are unchanged by this section.

Rule (`PeriodSkyRule`, PeriodCore):

| Cycle | Visual | Text |
|---|---|---|
| Period day (`menstrual`, cycle days 1–5), day 06:00–17:59 | Rain scene | `Day N` (N = cycle day, 1–5) |
| Period day, night 18:00–05:59 | Thunderstorm scene | `Day N` |
| Any other phase, or nothing logged | None: no scene, no text | Standard system widget background (`Rectangle().fill(.background)`), not a clear fill, which showed WidgetKit's white tile. Engineer to confirm the look on device. |

- Engineer decision: the detail reads `Day N` (1-based), matching the app's day numbering.
- Widget: animated scenery, static text (engineer decision, 2026-12-09: "static text, animated scenery, as high fps as possible"). The rain (day) or thunderstorm (night) scene is pre-rendered as timeline entries at 30 fps for a loop of up to 6 seconds, starting at the reload time. The loop ends at the next 00:00, 06:00, or 18:00 boundary if that is sooner. The widget then reloads, which plays the next loop and changes the scene on time. `Day N` does not animate.
- Platform limit: WidgetKit runs no continuous animation. Motion plays only during a loop; the system's reload budget decides how often loops run. Between loops the widget shows the last frame.
- Widget frames use the widget's own display size and the rain state is pre-computed with the fixed seed, so the frames are deterministic. Thunderstorm clouds drift with the frame time. Lightning is not part of the widget loop; the live app keeps it.
- Scenes are shared through PeriodCore's public `PeriodWeatherSky`; no copy in the widget target.
- Text is shared through PeriodCore's public `PeriodSkyTitle`: `Day N` in rounded bold large title, white, one line (minimum scale 0.5), centred at the top of the sky. Widgets use this view; the Watch uses the main screen text (v2.2). Each target sets its own frame and padding. The Lock Screen rectangular accessory keeps the system-tinted headline text only (no scene, no title view).
- Per-platform layout, not Mac-specific: widget families as today (system small, system medium on Mac; plus accessory rectangular on iPhone/iPad).
- Localization: `Day N` text is English in this increment, matching the existing app's strings. Translation to the 14 supported languages is an open item.
- Acceptance: period day shows the scene and `Day N`; non-period day and no data show nothing; the widget reloads at 00:00, 06:00, and 18:00, and each loop animates the scenery at 30 fps while `Day N` stays still; Reduce Motion shows a still frame; text is not colour-only.

## Watch: sync and parity (v2.2, page 1 changed in v2.3)

- v2.3 (2026-12-28, advisor decision recorded for the engineer to confirm): Watch page 1 shows one day-count line over the weather scene, from `CyclePresentation.watchDayCountText`:
  - Period days: `Day N` (1-based, the same as the widget and the iPhone's `DAY` numeral).
  - Other days: `N days until period`. Late: `N days late`.
  - Nothing logged: the headline `No period logged yet`, and below it `Swipe up to log a period.`. VoiceOver reads both lines.
  - Saved file unreadable: the headline `Could not read saved data.` (the error capsule on page 2 explains the options).
  - Page 1 does not show the phase line, the next-period line, or the disclaimer. Page 2 shows the two actions, the error capsule, then the disclaimer `Estimates only. Not for contraception or medical decisions.`
- The Watch app shows the main screen weather scene for every condition, including no data (engineer decision, 2026-12-09). Scenes, palettes and `WeatherCondition` match the iPhone.
- The Watch log syncs through WatchConnectivity and CloudKit (see Data and sharing). Until the first sync completes, the watch shows what it last saved.
- Always-On (`isLuminanceReduced`) and Reduce Motion: every scene shows its static frame; no animation, and all text remains.
- Sync acceptance: a period logged on the iPhone appears on the Watch after sync; an undo on either device removes the entry on the other; a DEBUG cycle pick on the iPhone (below) appears on the Watch after sync; a mismatch is logged and fixed.

## Motion

- Frame rate: no scene caps its timeline. Animations run at the display's maximum refresh rate: 120 fps on devices that support it (ProMotion), 60 fps on the rest. The iPhone app sets `CADisableMinimumFrameDurationOnPhone` so iPhone also reaches 120 fps. The system may still lower the rate (for example in Low Power Mode). All motion is driven by elapsed time, so speed does not change with the rate.

- Ambient: rain (60 streaks, 120 on storms) at the display rate, with splashes and beads; lightning on storms only; sand gusts and the sun fade in the red-sun scene; glint sweeps in the sunny scene.
- Sunny glyph pulses slowly.
- The numeral and glyph use content transitions on change.
- No data: display-rate drift for fog and cloud, breathing fog, the tarn cat's-paw and star twinkle. The timeline pauses while the scene is inactive. Reduce Motion, Always-On and the widget or watch static frame show the frozen frame (a flag: drifts at their t = 0 value, twinkle at 1).
- Reduce Motion: no rain, no lightning, no sand, no glint sweeps, no fade cycle. Each scene keeps its static frame (sun, clouds, haze) and all text remains.

## Accessibility

- Dynamic Type: text uses text styles; the numeral is fixed in size per platform and does not scale above the platform maximum (see the design specs for the cap).
- VoiceOver: the hero is one element, e.g. `Day 12, Luteal, Clear night. Next period in 16 days.` Buttons keep text labels.
- No data: white text over the centre band is 5.2:1 or better (band ceiling #656D7D; the computed day maximum is 5.43:1, and the night band is brighter-limited to 8.56:1 with stars capped at 0.25).
- Contrast: white text on every palette is checked in the design specs (4.5:1 or better on mid stops). Increase Contrast: the design specs add a darker scrim.

## Cycle math (estimates, unchanged)

- Default cycle 28 days; average of up to the last 6 intervals, clamped 21–45.
- Period length 5 days (days 1–5 are `Period`).
- Ovulation: cycle length − 14. Fertile window: ovulation − 5 through ovulation + 1.

## Data and sharing (unchanged)

- File `period-log.json`, App Group `group.vahidghanbarpour.periodtracker` (matches the entitlements of the iPhone app, widget, and Watch app) on iPhone, iPad, and Mac.
- `period-log.json` holds a snapshot: the log plus `updatedAt`, the time it last changed. A file from before this change (a bare log) loads with its file modification date as `updatedAt`.
- Devices: iPhone, iPad, and Mac share the App Group file. The widget reads the same file. The Watch keeps its own file in its app sandbox.
- Sync (CloudKit, private database, container `iCloud.com.vahidghanbarpour.periodtracker`): one record `PeriodLogSnapshot` named `period-log` holds the snapshot. Each device syncs on launch, when the app becomes active, and after each change. The Watch syncs on launch and when it becomes active.
- Companion path (WatchConnectivity, iPhone and Watch only): each device sends its snapshot with `updateApplicationContext` after each change and after each sync. The receiving device applies the same rule as CloudKit. A device that holds the newer snapshot sends it back once, so the other device converges. The Watch does not need an iCloud account for this path, so it works when CloudKit does not. The companion path does not replace CloudKit: iPad and Mac still sync only through CloudKit.
- Companion failures are logged as `sync.companion.failed`. A failed companion send does not stop the CloudKit sync.
- Rule: the newer snapshot wins as a whole, so an undo on one device removes the entry everywhere. Equal timestamps with different logs: the remote copy wins, so every device converges.
- Mismatch: every mismatch is logged (`sync.mismatch`) before it is fixed. After the fix both copies are read back and compared; a copy that still differs is logged (`sync.verify.failed`). Every sync failure is logged. No sync error is shown to the user in this increment; the device keeps its own log until the next attempt.
- Known limit: if two devices change the log while offline, the older change is lost when they sync.
- Without iCloud (signed out or unavailable), each device works on its own log and syncs once iCloud is available.

## Acceptance criteria

1. Weather mapping matches the table for every phase at 05:59, 06:00, 17:59, and 18:00 (unit tests).
2. Logging today sets the scene to the period weather; undo reverts it; the button and undo states match the rules above.
3. Nothing scrolls on any platform (Watch pages are vertical pages, each page fits its screen).
4. No data shows `No data`, no numeral, and the empty message.
5. Next-period wording is the same as the widget and the app.

## Development toolbar (DEBUG builds only)

`DevSceneToolbar` (PeriodCore) adds a toolbar to iPhone, iPad, and Mac DEBUG builds to preview states:

- Time: Live, Day (12:00), Night (23:00). Screen only; never changes the log.
- Cycle (v2.2): Live, Period, No period, Late (shows the red sky), No data. Each pick other than Live writes a matching log to the saved log, so it syncs to the Watch (engineer decision, 2026-12-09). Each writes a log whose computed status matches the screen override: Period is cycle day 2 (phase menstrual), No period is cycle day 12 (follicular), Late is 3 days past the expected start, No data is an empty log. The coder verifies these with `CycleCalculator`. Live restores the log as it was before the first Cycle pick (engineer-approved default: none of the user's data is lost).
- State: Normal, Logged today, Save error, Load error. Screen only.
- Reset returns Time, State and Cycle to live values, and restores the log as above.
- After a relaunch the toolbar shows Live while the saved log still holds the last pick. Press Live or Reset to restore the pre-pick log (known limitation, v2.2).

Release builds do not include this code. Apple Watch has no toolbar in this version; the Watch shows whatever the saved log produces.

## Decisions (engineer, 2026-12-09)

1. Architecture: the new noData and Watch work follows the existing PeriodCore layout as an explicit exception to `docs/ai-guidelines/architecture.md`. The exception is recorded in `docs/apps/PeriodTracker/README.md`.
2. Watch: full iPhone parity (see Watch section). Widgets keep the period-only sky.
3. Debug: Cycle picks write the saved log (see Development toolbar). A pick stays active across relaunch until Live or Reset (engineer decision, 2026-12-09, "Keep fake until Reset").

## Open items (engineer)

1. Confirm the Forecast concept and the fixed 06:00/18:00 boundary.
2. Confirm the palette and text choices in the design specs (designers chose them).
3. Lightning and rain are built for the main screen only; the widget is unchanged.
4. Mac: confirm the Mac-only features in the Mac spec (keyboard, menu command).
5. Watch fit at 41 mm: the Watch spec's page layout must be checked on device.
6. Debug picks and CloudKit: a DEBUG build writes its fake log to the shared CloudKit copy. Confirm whether DEBUG uses the release container. If it does, a dev build on a real iCloud account can overwrite the user's remote log, and the only backup is on the device.
7. Debug Live/Reset: real starts logged while a pick is active are discarded when the pre-pick log is restored. Choose: keep the current behaviour and document it, or merge the starts logged since the pick.
8. Localization: the Watch and DEBUG strings, and the save-error message, are English literals. The repository has no Localization module yet, so these wait for one (architecture.md requires it for every view string).
