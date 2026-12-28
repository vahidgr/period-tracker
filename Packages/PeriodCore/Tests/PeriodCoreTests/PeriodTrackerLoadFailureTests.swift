import Foundation
import Testing
@testable import PeriodCore

@MainActor
@Suite struct PeriodTrackerLoadFailureTests {
    let temporary = TemporaryFolders()
    let calendar = Calendar(identifier: .gregorian)
    let unreadable = Data("broken".utf8)

    nonisolated func day(_ d: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: d, hour: 10))!
    }

    /// A repository whose file exists but cannot be decoded, so the model starts in the load-failed state.
    func corruptRepository() throws -> PeriodLogRepository {
        let repository = PeriodLogRepository(fileURL: temporary.fileURL())
        try FileManager.default.createDirectory(at: repository.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try unreadable.write(to: repository.fileURL)
        return repository
    }

    func setPermissions(_ url: URL, _ mode: Int) throws {
        try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url.path)
    }

    @Test func validFileLeavesWritesEnabled() throws {
        let repository = PeriodLogRepository(fileURL: temporary.fileURL())
        try repository.save(PeriodLog(starts: [day(1)]))
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(3) })
        #expect(model.isLoadFailed == false)
        #expect(model.canLog)
    }

    @Test func corruptFileBlocksWritesAndKeepsTheFileUnchanged() throws {
        let repository = try corruptRepository()
        let observability = RecordingObservabilityService()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) }, observability: observability)
        #expect(model.isLoadFailed)
        #expect(model.canLog == false)

        model.logPeriodStartToday()

        #expect(model.log.starts.isEmpty)
        #expect(try Data(contentsOf: repository.fileURL) == unreadable)
        #expect(observability.events.contains("viewModel.write.blocked"))
    }

    @Test func undoIsBlockedAndKeepsTheFileUnchanged() throws {
        let repository = try corruptRepository()
        let observability = RecordingObservabilityService()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) }, observability: observability)

        model.undoLastStart()

        #expect(model.log.starts.isEmpty)
        #expect(try Data(contentsOf: repository.fileURL) == unreadable)
        #expect(observability.events.contains("viewModel.write.blocked"))
    }

    @Test func startOverMovesTheCorruptFileAsideAndUnblocks() throws {
        let repository = try corruptRepository()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) })
        #expect(model.errorMessage == "Could not read saved data.")

        model.startOverAfterLoadFailure()

        #expect(model.isLoadFailed == false)
        #expect(model.canLog)
        #expect(model.errorMessage == nil)
        #expect(model.log == PeriodLog())
        #expect(!FileManager.default.fileExists(atPath: repository.fileURL.path))
        let backup = repository.fileURL.deletingLastPathComponent()
            .appendingPathComponent("period-log.unreadable-20260105-100000.json")
        #expect(try Data(contentsOf: backup) == unreadable)

        model.logPeriodStartToday()
        #expect(model.isLoggedToday)
        #expect(try repository.load().starts.count == 1)
    }

    @Test func startOverDoesNothingWhenTheLoadSucceeded() throws {
        let repository = PeriodLogRepository(fileURL: temporary.fileURL())
        try repository.save(PeriodLog(starts: [day(1)]))
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(3) })

        model.startOverAfterLoadFailure()

        #expect(model.log.starts == [day(1)])
        #expect(try repository.load().starts == [day(1)])
    }

    @Test func failedMoveKeepsTheBlockAndLogsTheFailure() throws {
        let repository = try corruptRepository()
        let folder = repository.fileURL.deletingLastPathComponent()
        let observability = RecordingObservabilityService()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) }, observability: observability)
        // A read-only folder lets the file be read but not renamed.
        try setPermissions(folder, 0o500)
        defer { try? setPermissions(folder, 0o755) }

        model.startOverAfterLoadFailure()

        #expect(model.isLoadFailed)
        #expect(model.canLog == false)
        #expect(model.errorMessage == "Could not read saved data.")
        #expect(observability.events.contains("viewModel.startOver.failed"))
        #expect(try Data(contentsOf: repository.fileURL) == unreadable)
    }

    #if DEBUG
    /// The DEBUG restore goes through `persist()`, which must refuse while the load has failed. The backup is kept.
    @Test func persistRefusesWhileTheLoadHasFailed() throws {
        let repository = try corruptRepository()
        let observability = RecordingObservabilityService()
        try DevLogBackupStore(repositoryURL: repository.fileURL).save(PeriodLog(starts: [day(1)]))
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) }, observability: observability)

        model.restoreDevLog()

        #expect(model.log.starts.isEmpty)
        #expect(observability.events.contains("viewModel.write.blocked"))
        #expect(try Data(contentsOf: repository.fileURL) == unreadable)
        #expect(DevLogBackupStore(repositoryURL: repository.fileURL).exists)
    }

    /// A dev cycle pick must not change the in-memory log while writes are blocked, and must not create a backup.
    @Test func devCyclePickIsBlockedWhileTheLoadHasFailed() throws {
        let repository = try corruptRepository()
        let observability = RecordingObservabilityService()
        let model = PeriodTrackerModel(repository: repository, calendar: calendar, now: { self.day(5) }, observability: observability)

        model.applyDevCycle(.period)

        #expect(model.log.starts.isEmpty)
        #expect(observability.events.contains("viewModel.write.blocked"))
        #expect(try Data(contentsOf: repository.fileURL) == unreadable)
        #expect(DevLogBackupStore(repositoryURL: repository.fileURL).exists == false)
    }
    #endif
}
