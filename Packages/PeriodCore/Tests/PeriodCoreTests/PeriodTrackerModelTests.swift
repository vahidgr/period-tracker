import Foundation
import Testing
@testable import PeriodCore

@MainActor
@Suite struct PeriodTrackerModelTests {
    let calendar = Calendar(identifier: .gregorian)

    func temporaryRepository() -> PeriodLogRepository {
        PeriodLogRepository(fileURL: FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("period-log.json"))
    }

    nonisolated func day(_ d: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: d, hour: 10))!
    }

    @Test func logToday_persistsAndUpdatesStatus() throws {
        let repository = temporaryRepository()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) })
        #expect(model.status == nil)
        model.logPeriodStartToday()
        #expect(model.isLoggedToday)
        #expect(model.status?.cycleDay == 1)
        #expect(try repository.load().starts.count == 1)
    }

    @Test func logTodayTwice_doesNotDuplicate() throws {
        let repository = temporaryRepository()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) })
        model.logPeriodStartToday()
        model.logPeriodStartToday()
        #expect(model.log.starts.count == 1)
    }

    @Test func undo_removesLatestAndPersists() throws {
        let repository = temporaryRepository()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) })
        #expect(model.canUndo == false)
        model.logPeriodStartToday()
        #expect(model.canUndo)
        model.undoLastStart()
        #expect(model.log.starts.isEmpty)
        #expect(try repository.load().starts.isEmpty)
    }

    @Test func loadsExistingLogOnInit() throws {
        let repository = temporaryRepository()
        var saved = PeriodLog()
        saved.logStart(on: day(1), calendar: calendar)
        try repository.save(saved)
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(3) })
        #expect(model.status?.cycleDay == 3)
        #expect(model.errorMessage == nil)
    }

    @Test func corruptFileSetsErrorAndStartsEmpty() throws {
        let repository = temporaryRepository()
        try FileManager.default.createDirectory(at: repository.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: repository.fileURL)
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(3) })
        #expect(model.errorMessage != nil)
        #expect(model.log.starts.isEmpty)
    }
}
