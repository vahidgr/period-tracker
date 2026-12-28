import SwiftUI

/// The single screen shared by the iOS, iPadOS, macOS, and watchOS apps.
/// The screen is the weather: a full-bleed scene chosen from the cycle and the device clock, with the cycle day as the hero.
/// Nothing scrolls. On Apple Watch the weather is page one and the two actions are page two.
public struct CycleSummaryView: View {
    private let model: PeriodTrackerModel
    #if os(watchOS)
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    #endif
    #if DEBUG
    @State private var dev = DevSceneOverride()
    #endif

    public init(model: PeriodTrackerModel) {
        self.model = model
    }

    public var body: some View {
        TimelineView(.everyMinute) { context in
            let hour = sceneHour(for: context.date)
            let condition = WeatherCondition.make(for: status, hour: hour)
            let isNight = WeatherCondition.isNight(hour: hour)
            ZStack {
                ForecastSky(
                    condition: condition,
                    isNight: isNight,
                    frozenAt: ForecastSky.frozenAt(alwaysOn: isAlwaysOn, date: context.date)
                )
                screen(condition: condition, isNight: isNight)
            }
        }
        .preferredColorScheme(.dark)
        .foregroundStyle(.white)
        #if DEBUG && !os(watchOS)
        .toolbar {
            DevSceneToolbarContent(
                override: $dev,
                onCycle: { model.applyDevCycle($0) },
                onReset: { model.restoreDevLog() }
            )
        }
        #endif
    }

    /// Always-On on Apple Watch: the sky draws one static frame (spec v2.2). Other platforms are never Always-On.
    private var isAlwaysOn: Bool {
        #if os(watchOS)
        isLuminanceReduced
        #else
        false
        #endif
    }

    /// Cycle status shown on screen. In DEBUG builds the dev toolbar may replace it.
    private var status: CycleStatus? {
        #if DEBUG
        dev.status(live: model.status, now: .now, calendar: .current)
        #else
        model.status
        #endif
    }

    private var isLoggedToday: Bool {
        #if DEBUG
        dev.isLoggedToday(live: model.isLoggedToday)
        #else
        model.isLoggedToday
        #endif
    }

    private var errorMessage: String? {
        #if DEBUG
        dev.errorMessage(live: model.errorMessage)
        #else
        model.errorMessage
        #endif
    }

    private func sceneHour(for date: Date) -> Int {
        let live = Calendar.current.component(.hour, from: date)
        #if DEBUG
        return dev.hour(live: live)
        #else
        return live
        #endif
    }

    @ViewBuilder
    private func screen(condition: WeatherCondition, isNight: Bool) -> some View {
        let palette = condition.palette(isNight: isNight)
        #if os(watchOS)
        TabView {
            VStack(spacing: 6) {
                Spacer(minLength: 0)
                watchWeather()
            }
            .padding(8)
            VStack(spacing: 8) {
                actions(palette: palette)
                footer
            }
            .padding(8)
        }
        .tabViewStyle(.verticalPage)
        #else
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            hero(condition: condition)
            actions(palette: palette)
            footer
        }
        .padding(20)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #endif
    }

    /// Apple Watch page one: when a cycle is logged, the one day-count line over the sky. With nothing logged, a
    /// headline and a hint to swipe up to log. VoiceOver reads the day count, or both no-data lines.
    private func watchWeather() -> some View {
        Group {
            if let line = CyclePresentation.watchDayCountText(for: status) {
                Text(line)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .accessibilityLabel(line)
            } else if model.isLoadFailed {
                // A corrupt file is not "nothing logged": say so, and point at the error capsule on page two.
                Text(CyclePresentation.watchLoadFailedHeadline)
                    .font(.headline)
                    .multilineTextAlignment(.center)
            } else {
                VStack(spacing: 4) {
                    Text(CyclePresentation.watchNoDataHeadline)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    Text(CyclePresentation.watchNoDataHint)
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// Cycle day, phase, and the next-period line.
    private func hero(condition: WeatherCondition) -> some View {
        VStack(spacing: 6) {
            if let status {
                Text("DAY")
                    .font(.subheadline.weight(.semibold))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.85))
                Text("\(status.cycleDay)")
                    .font(.system(size: numeralSize, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(status.cycleDay)))
                Text("\(status.phase.title) · \(condition.title)")
                    .font(.headline)
                Text(CyclePresentation.nextPeriodText(daysUntilNextPeriod: status.daysUntilNextPeriod))
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            } else {
                Text("No period logged yet")
                    .font(.title3.bold())
                Text("Tap below on the first day of your period.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
        }
        .animation(.smooth, value: condition)
        .accessibilityElement(children: .combine)
    }

    private func actions(palette: ForecastPalette) -> some View {
        VStack(spacing: 10) {
            Button(isLoggedToday ? "Logged today" : "Period started today") {
                model.logPeriodStartToday()
            }
            .buttonStyle(.borderedProminent)
            .tint(palette.tint)
            .foregroundStyle(palette.label)
            .controlSize(controlSize)
            .logShortcut()
            .disabled(isLoggedToday || !model.canLog)
            .frame(maxWidth: 320)

            Button("Undo last entry") {
                model.undoLastStart()
            }
            .buttonStyle(.bordered)
            .tint(.white)
            .controlSize(controlSize)
            .undoShortcut()
            .disabled(!model.canUndo || !model.canLog)

            // The capsule always takes its height, so the hero and buttons do not move when an error appears or clears.
            Text(errorMessage ?? " ")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(hex: 0xB3261E), in: .capsule)
                .multilineTextAlignment(.center)
                .opacity(errorMessage == nil ? 0 : 1)
                .accessibilityHidden(errorMessage == nil)

            // Shown only after a load failure. Moves the unreadable file aside and starts with an empty log.
            if model.isLoadFailed {
                Button("Start over") {
                    model.startOverAfterLoadFailure()
                }
                .buttonStyle(.bordered)
                .tint(.white)
                .controlSize(controlSize)
            }
        }
    }

    private var footer: some View {
        Text("Estimates only. Not for contraception or medical decisions.")
            .font(.caption2)
            .foregroundStyle(.white.opacity(0.7))
            .multilineTextAlignment(.center)
    }

    private var numeralSize: CGFloat {
        #if os(watchOS)
        56
        #else
        96
        #endif
    }

    private var controlSize: ControlSize {
        #if os(watchOS)
        .small
        #else
        .large
        #endif
    }
}

private extension View {
    /// Return logs today. Keyboard shortcuts exist on iOS, iPadOS and macOS only.
    @ViewBuilder func logShortcut() -> some View {
        #if os(watchOS)
        self
        #else
        keyboardShortcut(.defaultAction)
        #endif
    }

    /// Command-Z undoes the last entry. Keyboard shortcuts exist on iOS, iPadOS and macOS only.
    @ViewBuilder func undoShortcut() -> some View {
        #if os(watchOS)
        self
        #else
        keyboardShortcut("z", modifiers: .command)
        #endif
    }
}
