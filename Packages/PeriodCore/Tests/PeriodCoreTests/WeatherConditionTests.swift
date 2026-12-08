import Foundation
import Testing
@testable import PeriodCore

@Suite struct WeatherConditionTests {
    func status(_ phase: CyclePhase) -> CycleStatus {
        CycleStatus(
            cycleDay: 3,
            phase: phase,
            cycleLength: 28,
            nextPeriodStart: Date(timeIntervalSince1970: 0),
            daysUntilNextPeriod: 10
        )
    }

    @Test func dayAndNightBoundariesOnTheDeviceClock() {
        #expect(!WeatherCondition.isNight(hour: 6))
        #expect(!WeatherCondition.isNight(hour: 17))
        #expect(WeatherCondition.isNight(hour: 18))
        #expect(WeatherCondition.isNight(hour: 5))
    }

    @Test func outOfRangeHoursCountAsNight() {
        #expect(WeatherCondition.isNight(hour: -1))
        #expect(WeatherCondition.isNight(hour: 24))
    }

    @Test func nonPeriodDayIsSunny() {
        #expect(WeatherCondition.make(for: status(.follicular), hour: 9) == .sunny)
        #expect(WeatherCondition.make(for: status(.fertile), hour: 17) == .sunny)
        #expect(WeatherCondition.make(for: status(.luteal), hour: 6) == .sunny)
    }

    @Test func nonPeriodNightIsClearNight() {
        #expect(WeatherCondition.make(for: status(.follicular), hour: 18) == .clearNight)
        #expect(WeatherCondition.make(for: status(.luteal), hour: 2) == .clearNight)
    }

    @Test func periodDayIsRain() {
        #expect(WeatherCondition.make(for: status(.menstrual), hour: 12) == .rain)
        #expect(WeatherCondition.make(for: status(.menstrual), hour: 6) == .rain)
    }

    @Test func periodNightIsThunderstorm() {
        #expect(WeatherCondition.make(for: status(.menstrual), hour: 22) == .thunderstorm)
        #expect(WeatherCondition.make(for: status(.menstrual), hour: 5) == .thunderstorm)
    }

    @Test func noLoggedDataIsNoDataAtAnyHour() {
        for hour in 0..<24 {
            #expect(WeatherCondition.make(for: nil, hour: hour) == .noData)
        }
    }

    @Test func everyConditionHasATitleAndSymbol() {
        for condition in WeatherCondition.allCases {
            #expect(!condition.title.isEmpty)
            #expect(!condition.symbolName.isEmpty)
        }
    }
}
