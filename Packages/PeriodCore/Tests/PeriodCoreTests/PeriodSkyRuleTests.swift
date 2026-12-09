import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodSkyRuleTests {
    let calendar = Calendar(identifier: .gregorian)

    func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    func log(_ starts: [Date]) -> PeriodLog {
        var log = PeriodLog()
        for start in starts { log.logStart(on: start, calendar: calendar) }
        return log
    }

    func status(_ phase: CyclePhase, cycleDay: Int = 1, daysUntil: Int = 27) -> CycleStatus {
        CycleStatus(
            cycleDay: cycleDay,
            phase: phase,
            cycleLength: 28,
            nextPeriodStart: Date(timeIntervalSince1970: 0),
            daysUntilNextPeriod: daysUntil
        )
    }

    /// A status for `day` from a real log that started on 1 January 2026.
    func calculatedStatus(on day: Date) -> CycleStatus? {
        CycleCalculator.status(for: log([date(2026, 1, 1)]), on: day, calendar: calendar)
    }

    // MARK: Sad paths

    @Test func noLoggedDataShowsNothingAtAnyHour() {
        for hour in 0..<24 {
            #expect(PeriodSkyRule.content(for: nil, hour: hour) == nil)
        }
    }

    @Test func noLoggedDataFromTheCalculatorShowsNothing() {
        let status = CycleCalculator.status(for: PeriodLog(), on: date(2026, 1, 1), calendar: calendar)
        #expect(PeriodSkyRule.content(for: status, hour: 12) == nil)
    }

    @Test func dayBeforeFirstLoggedStartShowsNothing() {
        #expect(PeriodSkyRule.content(for: calculatedStatus(on: date(2025, 12, 31)), hour: 12) == nil)
    }

    @Test func everyNonPeriodPhaseShowsNothing() {
        for phase in [CyclePhase.follicular, .fertile, .luteal] {
            for hour in [6, 12, 17, 18, 22, 5] {
                #expect(PeriodSkyRule.content(for: status(phase), hour: hour) == nil)
            }
        }
    }

    @Test func nonPeriodDaysFromTheCalculatorShowNothing() throws {
        // Day 8 is follicular and day 14 is fertile in a 28-day cycle starting 1 January.
        let follicular = try #require(calculatedStatus(on: date(2026, 1, 8)))
        let fertile = try #require(calculatedStatus(on: date(2026, 1, 14)))
        #expect(follicular.phase == .follicular)
        #expect(fertile.phase == .fertile)
        #expect(PeriodSkyRule.content(for: follicular, hour: 12) == nil)
        #expect(PeriodSkyRule.content(for: fertile, hour: 22) == nil)
    }

    @Test func lateMenstrualStatusShowsNothing() {
        // A period day cannot be late; the guard is defensive and must still return nothing.
        #expect(PeriodSkyRule.content(for: status(.menstrual, daysUntil: -1), hour: 12) == nil)
        #expect(PeriodSkyRule.content(for: status(.menstrual, daysUntil: -1), hour: 22) == nil)
    }

    // MARK: Period days

    @Test func periodDayShowsRainByDay() throws {
        let day = try #require(calculatedStatus(on: date(2026, 1, 1)))
        for hour in [6, 17] {
            let content = try #require(PeriodSkyRule.content(for: day, hour: hour))
            #expect(content.condition == .rain)
            #expect(content.isNight == false)
            #expect(content.title == "Day 1")
        }
    }

    @Test func periodNightShowsThunderstormAtNight() throws {
        let day = try #require(calculatedStatus(on: date(2026, 1, 1)))
        for hour in [18, 5] {
            let content = try #require(PeriodSkyRule.content(for: day, hour: hour))
            #expect(content.condition == .thunderstorm)
            #expect(content.isNight == true)
            #expect(content.title == "Day 1")
        }
    }

    @Test func boundariesAtSixAndEighteenOClock() throws {
        let day = try #require(calculatedStatus(on: date(2026, 1, 1)))
        #expect(PeriodSkyRule.content(for: day, hour: 5)?.condition == .thunderstorm)
        #expect(PeriodSkyRule.content(for: day, hour: 6)?.condition == .rain)
        #expect(PeriodSkyRule.content(for: day, hour: 17)?.condition == .rain)
        #expect(PeriodSkyRule.content(for: day, hour: 18)?.condition == .thunderstorm)
    }

    @Test func dayNumberMatchesTheCalculatedCycleDay() throws {
        for offset in 0..<5 {
            let day = try #require(calculatedStatus(on: date(2026, 1, 1 + offset)))
            let content = try #require(PeriodSkyRule.content(for: day, hour: 12))
            #expect(content.dayNumber == day.cycleDay)
            #expect(content.dayNumber == offset + 1)
            #expect(content.title == "Day \(offset + 1)")
        }
    }

    @Test func periodDayContentMatchesTheWeatherRule() throws {
        let day = try #require(calculatedStatus(on: date(2026, 1, 2)))
        for hour in 0..<24 {
            let content = try #require(PeriodSkyRule.content(for: day, hour: hour))
            #expect(content.condition == WeatherCondition.make(for: day, hour: hour))
            #expect(content.isNight == WeatherCondition.isNight(hour: hour))
        }
    }
}
