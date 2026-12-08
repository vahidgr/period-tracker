import SwiftUI

/// The single screen shared by the iOS, iPadOS, macOS, and watchOS apps.
/// The screen is the weather: a full-bleed scene chosen from the cycle and the device clock, with the cycle day as the hero.
/// Nothing scrolls. On Apple Watch the weather is page one and the two actions are page two.
public struct CycleSummaryView: View {
    private let model: PeriodTrackerModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(model: PeriodTrackerModel) {
        self.model = model
    }

    public var body: some View {
        TimelineView(.everyMinute) { context in
            let hour = Calendar.current.component(.hour, from: context.date)
            let condition = WeatherCondition.make(for: model.status, hour: hour)
            let isNight = WeatherCondition.isNight(hour: hour)
            ZStack {
                ForecastSky(condition: condition, isNight: isNight)
                screen(condition: condition, isNight: isNight)
            }
        }
        .preferredColorScheme(.dark)
        .foregroundStyle(.white)
    }

    @ViewBuilder
    private func screen(condition: WeatherCondition, isNight: Bool) -> some View {
        let palette = condition.palette(isNight: isNight)
        #if os(watchOS)
        TabView {
            VStack(spacing: 6) {
                Spacer(minLength: 0)
                hero(condition: condition, palette: palette)
                footer
            }
            .padding(8)
            VStack(spacing: 8) {
                actions(palette: palette)
            }
            .padding(8)
        }
        .tabViewStyle(.verticalPage)
        #else
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            hero(condition: condition, palette: palette)
            actions(palette: palette)
            footer
        }
        .padding(20)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #endif
    }

    /// Weather symbol, cycle day, phase, and the next-period line.
    private func hero(condition: WeatherCondition, palette: ForecastPalette) -> some View {
        VStack(spacing: 6) {
            Image(systemName: condition.symbolName)
                .font(.system(size: glyphSize, weight: .regular))
                .symbolRenderingMode(.palette)
                .foregroundStyle(palette.glyph, .white.opacity(0.9))
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.pulse, options: .repeating.speed(0.5), isActive: condition == .sunny && !reduceMotion)
                .accessibilityHidden(true)

            if let status = model.status {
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
            Button(model.isLoggedToday ? "Logged today" : "Period started today") {
                model.logPeriodStartToday()
            }
            .buttonStyle(.borderedProminent)
            .tint(palette.tint)
            .foregroundStyle(palette.label)
            .controlSize(controlSize)
            .logShortcut()
            .disabled(model.isLoggedToday)
            .frame(maxWidth: 320)

            Button("Undo last entry") {
                model.undoLastStart()
            }
            .buttonStyle(.bordered)
            .tint(.white)
            .controlSize(controlSize)
            .undoShortcut()
            .disabled(!model.canUndo)

            if let error = model.errorMessage {
                Text(error)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(hex: 0xB3261E), in: .capsule)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var footer: some View {
        Text("Estimates only. Not for contraception or medical decisions.")
            .font(.caption2)
            .foregroundStyle(.white.opacity(0.7))
            .multilineTextAlignment(.center)
    }

    private var glyphSize: CGFloat {
        #if os(watchOS)
        48
        #else
        72
        #endif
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
