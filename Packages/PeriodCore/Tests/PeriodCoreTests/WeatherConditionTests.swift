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

    func late(_ phase: CyclePhase, days: Int = -3) -> CycleStatus {
        CycleStatus(
            cycleDay: 30,
            phase: phase,
            cycleLength: 28,
            nextPeriodStart: Date(timeIntervalSince1970: 0),
            daysUntilNextPeriod: days
        )
    }

    @Test func lateDayIsRedSky() {
        #expect(WeatherCondition.make(for: late(.luteal), hour: 12) == .redSky)
        #expect(WeatherCondition.make(for: late(.luteal), hour: 6) == .redSky)
        #expect(WeatherCondition.make(for: late(.luteal, days: -1), hour: 17) == .redSky)
    }

    @Test func lateNightIsRedSkyAtNight() {
        #expect(WeatherCondition.make(for: late(.luteal), hour: 18) == .redSkyNight)
        #expect(WeatherCondition.make(for: late(.luteal), hour: 2) == .redSkyNight)
    }

    @Test func lateTakesPrecedenceOverThePhase() {
        #expect(WeatherCondition.make(for: late(.follicular), hour: 9) == .redSky)
        #expect(WeatherCondition.make(for: late(.fertile), hour: 22) == .redSkyNight)
    }

    @Test func expectedTodayIsNotLate() {
        #expect(WeatherCondition.make(for: late(.luteal, days: 0), hour: 12) == .sunny)
        #expect(WeatherCondition.make(for: late(.luteal, days: 0), hour: 22) == .clearNight)
    }

    @Test func redSkyTitlesAndSymbolsDistinguishDayAndNight() {
        #expect(WeatherCondition.redSky.title == "Red sky")
        #expect(WeatherCondition.redSkyNight.title == "Red sky at night")
        #expect(WeatherCondition.redSky.symbolName == "sunset.fill")
        #expect(WeatherCondition.redSkyNight.symbolName == "moon.haze.fill")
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
