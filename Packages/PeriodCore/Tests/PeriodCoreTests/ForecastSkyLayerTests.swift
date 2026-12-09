import Testing
@testable import PeriodCore

@MainActor
@Suite struct ForecastSkyLayerTests {
    @Test func noDataMapsToTheMoorScene() {
        #expect(ForecastSky.layer(for: .noData) == .noDataMoor)
    }

    @Test func clearNightStaysEmpty() {
        #expect(ForecastSky.layer(for: .clearNight) == .none)
    }

    @Test func otherConditionsKeepTheirScenes() {
        #expect(ForecastSky.layer(for: .sunny) == .sunny)
        #expect(ForecastSky.layer(for: .rain) == .rain)
        #expect(ForecastSky.layer(for: .thunderstorm) == .thunderstorm)
        #expect(ForecastSky.layer(for: .redSky) == .redSun)
        #expect(ForecastSky.layer(for: .redSkyNight) == .redSun)
    }

    @Test func everyConditionMapsToAnExpectedLayer() {
        let layers = Set(WeatherCondition.allCases.map { ForecastSky.layer(for: $0) })
        #expect(layers == [.sunny, .rain, .thunderstorm, .redSun, .noDataMoor, .none])
        #expect(WeatherCondition.allCases.count == 7)
    }
}
