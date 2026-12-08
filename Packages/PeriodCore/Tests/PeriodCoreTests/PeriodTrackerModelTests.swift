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

    @Test func missingFileLogsNothing() {
        let observability = RecordingObservabilityService()
        let repository = temporaryRepository()
        _ = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(3) }, observability: observability)
        #expect(observability.events.isEmpty)
    }

    @Test func successfulLogAndUndoLogNothing() {
        let observability = RecordingObservabilityService()
        let repository = temporaryRepository()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) }, observability: observability)
        model.logPeriodStartToday()
        model.undoLastStart()
        #expect(observability.events.isEmpty)
    }

    @Test func corruptFileLogsLoadFailure() throws {
        let observability = RecordingObservabilityService()
        let repository = temporaryRepository()
        try FileManager.default.createDirectory(at: repository.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: repository.fileURL)
        _ = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(3) }, observability: observability)
        #expect(observability.events.contains("viewModel.load.failed"))
    }

    @Test func failedSaveLogsSaveFailure() throws {
        let observability = RecordingObservabilityService()
        // A regular file where the parent directory should be makes the save fail; the load still succeeds.
        let blocker = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("blocker")
        try FileManager.default.createDirectory(at: blocker.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("blocker".utf8).write(to: blocker)
        let repository = PeriodLogRepository(fileURL: blocker.appendingPathComponent("period-log.json"))
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) }, observability: observability)
        model.logPeriodStartToday()
        #expect(model.errorMessage != nil)
        #expect(observability.events.contains("viewModel.save.failed"))
        try? FileManager.default.removeItem(at: blocker.deletingLastPathComponent())
    }
}
