import Foundation
import Testing
@testable import PeriodCore

@Suite struct CycleCalculatorTests {
    let calendar = Calendar(identifier: .gregorian)

    func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    func log(_ starts: [Date]) -> PeriodLog {
        var log = PeriodLog()
        for start in starts { log.logStart(on: start, calendar: calendar) }
        return log
    }

    @Test func defaultsTo28WithFewerThanTwoStarts() {
        #expect(CycleCalculator.cycleLength(for: log([]), calendar: calendar) == 28)
        #expect(CycleCalculator.cycleLength(for: log([date(2026, 1, 1)]), calendar: calendar) == 28)
    }

    @Test func averagesRecentIntervals() {
        // Intervals: 30, 26 -> average 28
        let starts = log([date(2026, 1, 1), date(2026, 1, 31), date(2026, 2, 26)])
        #expect(CycleCalculator.cycleLength(for: starts, calendar: calendar) == 28)
    }

    @Test func clampsImplausibleAverages() {
        let short = log([date(2026, 1, 1), date(2026, 1, 8)])
        #expect(CycleCalculator.cycleLength(for: short, calendar: calendar) == CycleCalculator.minimumCycleLength)
        let long = log([date(2026, 1, 1), date(2026, 3, 1)])
        #expect(CycleCalculator.cycleLength(for: long, calendar: calendar) == CycleCalculator.maximumCycleLength)
    }

    @Test func statusIsNilBeforeAnyLoggedStart() {
        let starts = log([date(2026, 1, 10)])
        #expect(CycleCalculator.status(for: starts, on: date(2026, 1, 9), calendar: calendar) == nil)
        #expect(CycleCalculator.status(for: PeriodLog(), on: date(2026, 1, 9), calendar: calendar) == nil)
    }

    @Test func firstDayOfPeriodIsDayOneInMenstrualPhase() throws {
        let starts = log([date(2026, 1, 1)])
        let status = try #require(CycleCalculator.status(for: starts, on: date(2026, 1, 1), calendar: calendar))
        #expect(status.cycleDay == 1)
        #expect(status.phase == .menstrual)
        #expect(status.daysUntilNextPeriod == 28)
    }

    @Test func ovulationWindowIsFertile() throws {
        // 28-day cycle: ovulation day 14, fertile days 9...15.
        let starts = log([date(2026, 1, 1)])
        let day9 = try #require(CycleCalculator.status(for: starts, on: date(2026, 1, 9), calendar: calendar))
        #expect(day9.cycleDay == 9)
        #expect(day9.phase == .fertile)
        let day15 = try #require(CycleCalculator.status(for: starts, on: date(2026, 1, 15), calendar: calendar))
        #expect(day15.phase == .fertile)
        let day16 = try #require(CycleCalculator.status(for: starts, on: date(2026, 1, 16), calendar: calendar))
        #expect(day16.phase == .luteal)
    }

    @Test func follicularBeforeFertileWindow() throws {
        let starts = log([date(2026, 1, 1)])
        let day8 = try #require(CycleCalculator.status(for: starts, on: date(2026, 1, 8), calendar: calendar))
        #expect(day8.phase == .follicular)
    }

    @Test func daysUntilNextPeriodCountsDown() throws {
        let starts = log([date(2026, 1, 1)])
        let status = try #require(CycleCalculator.status(for: starts, on: date(2026, 1, 20), calendar: calendar))
        #expect(status.cycleDay == 20)
        #expect(status.daysUntilNextPeriod == 9)
        #expect(status.nextPeriodStart == calendar.startOfDay(for: date(2026, 1, 29)))
    }

    @Test func lateNextPeriodIsNegative() throws {
        let starts = log([date(2026, 1, 1)])
        let status = try #require(CycleCalculator.status(for: starts, on: date(2026, 1, 31), calendar: calendar))
        #expect(status.daysUntilNextPeriod == -2)
    }

    @Test func usesLatestStartNotEarlierOne() throws {
        let starts = log([date(2026, 1, 1), date(2026, 1, 29)])
        let status = try #require(CycleCalculator.status(for: starts, on: date(2026, 2, 1), calendar: calendar))
        #expect(status.cycleDay == 4)
    }
}
