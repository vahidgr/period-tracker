import Foundation
import Testing
@testable import PeriodCore

@Suite struct CyclePresentationTests {
    func status(day: Int, length: Int = 28) -> CycleStatus {
        CycleStatus(
            cycleDay: day,
            phase: .follicular,
            cycleLength: length,
            nextPeriodStart: Date(timeIntervalSince1970: 0),
            daysUntilNextPeriod: 0
        )
    }

    @Test func progressStartsAtZeroOnDayOne() {
        #expect(CyclePresentation.cycleProgress(for: status(day: 1)) == 0)
    }

    @Test func progressGrowsEachDay() {
        let day5 = CyclePresentation.cycleProgress(for: status(day: 5))
        let day6 = CyclePresentation.cycleProgress(for: status(day: 6))
        #expect(day6 > day5)
        #expect(abs(day5 - 4.0 / 28.0) < 1e-9)
    }

    @Test func progressStaysBelowOneOnTheLastDay() {
        let last = CyclePresentation.cycleProgress(for: status(day: 28))
        #expect(last < 1)
        #expect(abs(last - 27.0 / 28.0) < 1e-9)
    }

    @Test func progressClampsOutOfRangeDays() {
        #expect(CyclePresentation.cycleProgress(for: status(day: 0)) == 0)
        #expect(CyclePresentation.cycleProgress(for: status(day: 40, length: 28)) == 1)
    }

    @Test func progressIsZeroForAnInvalidCycleLength() {
        #expect(CyclePresentation.cycleProgress(for: status(day: 3, length: 0)) == 0)
    }

    @Test func nextPeriodTextCoversLateTodayFutureAndTomorrow() {
        #expect(CyclePresentation.nextPeriodText(daysUntilNextPeriod: -3) == "Period 3 days late")
        #expect(CyclePresentation.nextPeriodText(daysUntilNextPeriod: -1) == "Period 1 days late")
        #expect(CyclePresentation.nextPeriodText(daysUntilNextPeriod: 0) == "Period expected today")
        #expect(CyclePresentation.nextPeriodText(daysUntilNextPeriod: 1) == "Next period in 1 day")
        #expect(CyclePresentation.nextPeriodText(daysUntilNextPeriod: 9) == "Next period in 9 days")
    }

    @Test func everyPhaseHasAnAccentAndTheAccentsAreDistinct() {
        let accents = CyclePhase.allCases.map(CyclePresentation.accent(for:))
        #expect(accents.count == CyclePhase.allCases.count)
        #expect(Set(accents).count == CyclePhase.allCases.count)
    }

    @Test func periodPhaseUsesRose() {
        #expect(CyclePresentation.accent(for: .menstrual) == .rose)
    }
}
