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

    func cycle(day: Int, phase: CyclePhase, untilNext: Int) -> CycleStatus {
        CycleStatus(
            cycleDay: day,
            phase: phase,
            cycleLength: 28,
            nextPeriodStart: Date(timeIntervalSince1970: 0),
            daysUntilNextPeriod: untilNext
        )
    }

    @Test func watchDayCountIsNilWhenNothingIsLogged() {
        #expect(CyclePresentation.watchDayCountText(for: nil) == nil)
    }

    @Test func watchDayCountCountsDaysSincePeriodOnPeriodDays() {
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 1, phase: .menstrual, untilNext: 27)) == "0 days since period")
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 2, phase: .menstrual, untilNext: 26)) == "1 day since period")
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 4, phase: .menstrual, untilNext: 24)) == "3 days since period")
    }

    @Test func watchDayCountCountsDaysUntilPeriodOnOtherDays() {
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 8, phase: .follicular, untilNext: 20)) == "20 days until period")
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 27, phase: .luteal, untilNext: 1)) == "1 day until period")
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 28, phase: .luteal, untilNext: 0)) == "0 days until period")
    }

    @Test func watchDayCountCountsDaysLateWhenThePeriodIsOverdue() {
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 31, phase: .luteal, untilNext: -3)) == "3 days late")
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 29, phase: .luteal, untilNext: -1)) == "1 day late")
    }

    @Test func watchDayCountShowsLatenessBeforeThePhase() {
        #expect(CyclePresentation.watchDayCountText(for: cycle(day: 2, phase: .menstrual, untilNext: -2)) == "2 days late")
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
