import Foundation
import Testing
@testable import PeriodCore

/// End-to-end: the user logs a period, the day passes, and undo runs. The weather follows the real model at each step.
@MainActor
@Suite struct ForecastFlowTests {
    let temporary = TemporaryFolders()
    final class Clock: @unchecked Sendable {
        var date: Date
        init(_ date: Date) { self.date = date }
    }

    let calendar = Calendar(identifier: .gregorian)

    func at(day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: day, hour: hour))!
    }

    @Test func weatherFollowsLoggingAndUndoThroughTheModel() throws {
        let clock = Clock(at(day: 5, hour: 10))
        let repository = PeriodLogRepository(fileURL: temporary.fileURL())
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { clock.date })

        // Nothing logged: no data at any hour, and the watch shows no day count.
        #expect(WeatherCondition.make(for: model.status, hour: 10) == .noData)
        #expect(WeatherCondition.make(for: model.status, hour: 22) == .noData)
        #expect(CyclePresentation.watchDayCountText(for: model.status) == nil)

        // Log today (day 1 of the cycle, a period day): rain by day, thunderstorm by night.
        // The watch shows only the days since the period started.
        model.logPeriodStartToday()
        #expect(WeatherCondition.make(for: model.status, hour: 10) == .rain)
        #expect(WeatherCondition.make(for: model.status, hour: 22) == .thunderstorm)
        #expect(CyclePresentation.watchDayCountText(for: model.status) == "0 days since period")

        // Ten days later the cycle is past the period: sun by day, moon at night.
        // The watch shows the days until the next period.
        clock.date = at(day: 15, hour: 10)
        #expect(model.status?.phase != .menstrual)
        #expect(WeatherCondition.make(for: model.status, hour: 10) == .sunny)
        #expect(WeatherCondition.make(for: model.status, hour: 22) == .clearNight)
        #expect(CyclePresentation.watchDayCountText(for: model.status)?.hasSuffix("days until period") == true)

        // Undo removes the start: no data again, and the change is saved.
        model.undoLastStart()
        #expect(WeatherCondition.make(for: model.status, hour: 10) == .noData)
        #expect(CyclePresentation.watchDayCountText(for: model.status) == nil)
        #expect(try repository.load().starts.isEmpty)
    }
}
