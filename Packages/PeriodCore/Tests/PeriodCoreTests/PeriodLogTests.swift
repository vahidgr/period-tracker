import Foundation
import Testing
@testable import PeriodCore

@Suite struct PeriodLogTests {
    let calendar = Calendar(identifier: .gregorian)

    func date(_ y: Int, _ m: Int, _ d: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }

    @Test func logStartNormalizesToStartOfDay() {
        var log = PeriodLog()
        let added = log.logStart(on: date(2026, 1, 10, hour: 18), calendar: calendar)
        #expect(added)
        #expect(log.starts == [calendar.startOfDay(for: date(2026, 1, 10))])
    }

    @Test func logStartIgnoresSameDayDuplicate() {
        var log = PeriodLog()
        log.logStart(on: date(2026, 1, 10, hour: 8), calendar: calendar)
        let added = log.logStart(on: date(2026, 1, 10, hour: 20), calendar: calendar)
        #expect(added == false)
        #expect(log.starts.count == 1)
    }

    @Test func startsStaySortedRegardlessOfInsertOrder() {
        var log = PeriodLog()
        log.logStart(on: date(2026, 3, 1), calendar: calendar)
        log.logStart(on: date(2026, 1, 1), calendar: calendar)
        log.logStart(on: date(2026, 2, 1), calendar: calendar)
        #expect(log.starts == log.starts.sorted())
        #expect(log.starts.count == 3)
    }

    @Test func removeLatestStartReturnsAndRemovesNewest() {
        var log = PeriodLog()
        log.logStart(on: date(2026, 1, 1), calendar: calendar)
        log.logStart(on: date(2026, 2, 1), calendar: calendar)
        let removed = log.removeLatestStart()
        #expect(removed == calendar.startOfDay(for: date(2026, 2, 1)))
        #expect(log.starts.count == 1)
    }

    @Test func removeLatestStartOnEmptyLogReturnsNil() {
        var log = PeriodLog()
        #expect(log.removeLatestStart() == nil)
        #expect(log.starts.isEmpty)
    }
}
