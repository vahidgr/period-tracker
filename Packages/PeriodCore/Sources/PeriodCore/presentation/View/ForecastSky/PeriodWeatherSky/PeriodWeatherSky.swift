import SwiftUI

/// The period-only sky for widgets and the watch. With `frozenAt` nil it is the live `ForecastSky`. With a date it is
/// a static frame of the same scene: no timeline, no task, no scene phase, and a fixed seed, so every render of the
/// same inputs is identical. A `PeriodSkyFrame` selects one frame of the animated widget loop (see `PeriodSkyMotion`):
/// rain and thunderstorm move through the loop's frames, and Reduce Motion shows that frame's still state.
public struct PeriodWeatherSky: View {
    let condition: WeatherCondition
    let isNight: Bool
    let frozenAt: Date?
    let frame: PeriodSkyFrame?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(condition: WeatherCondition, isNight: Bool, frozenAt: Date?) {
        self.condition = condition
        self.isNight = isNight
        self.frozenAt = frozenAt
        self.frame = nil
    }

    /// One frame of the widget loop. Reduce Motion shows the frame's time as a still frame.
    public init(condition: WeatherCondition, isNight: Bool, frame: PeriodSkyFrame) {
        self.condition = condition
        self.isNight = isNight
        self.frozenAt = nil
        self.frame = frame
    }

    public var body: some View {
        if let frame, !reduceMotion, PeriodSkyMotion.rainIntensity(for: condition) != nil {
            animatedSky(frame)
        } else if staticDate != nil {
            frozenSky
        } else {
            ForecastSky(condition: condition, isNight: isNight)
        }
    }

    /// The date for the static frame: the explicit frozen date, or the frame's date when only a frame is given.
    private var staticDate: Date? {
        frozenAt ?? frame?.date
    }

    /// Gradient plus one pre-computed frame of the rain or thunderstorm loop.
    private func animatedSky(_ frame: PeriodSkyFrame) -> some View {
        let palette = condition.palette(isNight: isNight)
        return ZStack {
            LinearGradient(colors: [palette.top, palette.bottom], startPoint: .top, endPoint: .bottom)
            switch Self.frozenLayer(for: condition) {
            case .thunderstorm:
                ThunderstormFrameView(palette: palette, rain: frame.rain, time: frame.date)
            default:
                RainFrameView(rain: frame.rain)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// Gradient plus the rain, thunderstorm or no-data frame. Other conditions show the gradient only.
    private var frozenSky: some View {
        let palette = condition.palette(isNight: isNight)
        return ZStack {
            LinearGradient(colors: [palette.top, palette.bottom], startPoint: .top, endPoint: .bottom)
            frozenScene(palette: palette)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    /// The scene layer for the static frame. Pure, so the mapping is unit-tested without rendering views.
    static func frozenLayer(for condition: WeatherCondition) -> ForecastSky.Layer {
        switch condition {
        case .rain: .rain
        case .thunderstorm: .thunderstorm
        case .noData: .noDataMoor
        case .sunny, .clearNight, .redSky, .redSkyNight: .none
        }
    }

    @ViewBuilder
    private func frozenScene(palette: ForecastPalette) -> some View {
        switch Self.frozenLayer(for: condition) {
        case .rain:
            RainScene(intensity: 0.5, frozenAt: staticDate)
        case .thunderstorm:
            ThunderstormScene(palette: palette, frozenAt: staticDate)
        case .noDataMoor:
            NoDataMoorScene(isNight: isNight, frozenAt: staticDate)
        default:
            EmptyView()
        }
    }
}
