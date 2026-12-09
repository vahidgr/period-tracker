import Testing
@testable import PeriodCore

@MainActor
@Suite struct PeriodWeatherSkyTests {
    @Test func frozenNoDataMapsToTheMoorScene() {
        #expect(PeriodWeatherSky.frozenLayer(for: .noData) == .noDataMoor)
    }

    @Test func frozenRainAndThunderstormKeepTheirFrames() {
        #expect(PeriodWeatherSky.frozenLayer(for: .rain) == .rain)
        #expect(PeriodWeatherSky.frozenLayer(for: .thunderstorm) == .thunderstorm)
    }

    @Test func frozenOtherConditionsShowGradientOnly() {
        for condition in [WeatherCondition.sunny, .clearNight, .redSky, .redSkyNight] {
            #expect(PeriodWeatherSky.frozenLayer(for: condition) == .none)
        }
    }
}
