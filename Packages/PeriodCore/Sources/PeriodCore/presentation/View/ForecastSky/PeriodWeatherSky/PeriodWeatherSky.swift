import SwiftUI

/// The period-only sky for widgets and the watch. With `frozenAt` nil it is the live `ForecastSky`. With a date it is
/// a static frame of the same scene: no timeline, no task, no scene phase, and a fixed seed, so every render of the
/// same inputs is identical. WidgetKit needs the static form for each timeline entry.
public struct PeriodWeatherSky: View {
    let condition: WeatherCondition
    let isNight: Bool
    let frozenAt: Date?

    public init(condition: WeatherCondition, isNight: Bool, frozenAt: Date?) {
        self.condition = condition
        self.isNight = isNight
        self.frozenAt = frozenAt
    }

    public var body: some View {
        if frozenAt != nil {
            frozenSky
        } else {
            ForecastSky(condition: condition, isNight: isNight)
        }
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
            RainScene(intensity: 0.5, frozenAt: frozenAt)
        case .thunderstorm:
            ThunderstormScene(palette: palette, frozenAt: frozenAt)
        case .noDataMoor:
            NoDataMoorScene(isNight: isNight, frozenAt: frozenAt)
        default:
            EmptyView()
        }
    }
}
