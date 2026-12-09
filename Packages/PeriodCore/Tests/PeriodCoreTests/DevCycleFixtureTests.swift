#if DEBUG
import Foundation
import Testing
@testable import PeriodCore

/// Each DEBUG cycle pick writes the log `DevCycleFixture` builds. Checked directly against `CycleCalculator`.
@Suite struct DevCycleFixtureTests {
    let calendar = Calendar(identifier: .gregorian)
    let now = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 1, day: 10, hour: 10))!

    func status(for cycle: DevSceneOverride.Cycle) throws -> CycleStatus {
        let log = try #require(DevCycleFixture.log(for: cycle, now: now, calendar: calendar))
        return try #require(CycleCalculator.status(for: log, on: now, calendar: calendar))
    }

    @Test func liveWritesNothing() {
        #expect(DevCycleFixture.log(for: .live, now: now, calendar: calendar) == nil)
    }

    @Test func noDataWritesAnEmptyLog() {
        #expect(DevCycleFixture.log(for: .noData, now: now, calendar: calendar) == PeriodLog())
    }

    @Test func periodIsCycleDayTwoOfMenstrualPhase() throws {
        let status = try status(for: .period)
        #expect(status.cycleDay == 2)
        #expect(status.phase == .menstrual)
        #expect(status.daysUntilNextPeriod == 27)
    }

    @Test func noPeriodIsCycleDayTwelveOfFollicularPhase() throws {
        let status = try status(for: .noPeriod)
        #expect(status.cycleDay == 12)
        #expect(status.phase == .follicular)
        #expect(status.daysUntilNextPeriod == 23)
    }

    @Test func lateIsThreeDaysPastTheExpectedStart() throws {
        let status = try status(for: .late)
        #expect(status.cycleDay == 28)
        #expect(status.daysUntilNextPeriod == -3)
    }
}
#endif
