#if DEBUG
import Foundation
import Testing
@testable import PeriodCore

/// DEBUG cycle picks write the saved log through the model, so they persist, sync, and restore on Live.
@MainActor
@Suite struct DevCycleWriteTests {
    let temporary = TemporaryFolders()
    let calendar = Calendar(identifier: .gregorian)

    nonisolated func day(_ d: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: d, hour: 10))!
    }

    func temporaryRepository() -> PeriodLogRepository {
        PeriodLogRepository(fileURL: temporary.fileURL())
    }

    func makeModel(
        repository: PeriodLogRepository,
        today: Int = 10,
        observability: RecordingObservabilityService = RecordingObservabilityService(),
        synchronizer: PeriodLogSynchronizer? = nil
    ) -> PeriodTrackerModel {
        PeriodTrackerModel(
            repository: repository,
            synchronizer: synchronizer,
            calendar: calendar,
            now: { self.day(today) },
            observability: observability
        )
    }

    /// A log saved before any dev pick, used to check that Live gives it back.
    func seedLog(in repository: PeriodLogRepository) throws -> PeriodLog {
        let seeded = PeriodLog(starts: [day(3)])
        try repository.save(PeriodLogSnapshot(log: seeded, updatedAt: day(4)))
        return seeded
    }

    // MARK: Each pick produces the CycleCalculator status it names

    @Test func periodPickWritesCycleDayTwoOfPeriod() throws {
        let repository = temporaryRepository()
        let model = makeModel(repository: repository)
        model.applyDevCycle(.period)
        #expect(model.status?.cycleDay == 2)
        #expect(model.status?.phase == .menstrual)
        #expect(model.status?.daysUntilNextPeriod == 27)
        #expect(CycleCalculator.status(for: try repository.load(), on: day(10), calendar: calendar) == model.status)
    }

    @Test func noPeriodPickWritesCycleDayTwelveOfFollicularPhase() throws {
        let repository = temporaryRepository()
        let model = makeModel(repository: repository)
        model.applyDevCycle(.noPeriod)
        #expect(model.status?.cycleDay == 12)
        #expect(model.status?.phase == .follicular)
        #expect(model.status?.daysUntilNextPeriod == 23)
        #expect(CycleCalculator.status(for: try repository.load(), on: day(10), calendar: calendar) == model.status)
    }

    @Test func latePickWritesPeriodThreeDaysPastExpected() throws {
        let repository = temporaryRepository()
        let model = makeModel(repository: repository)
        model.applyDevCycle(.late)
        #expect(model.status?.daysUntilNextPeriod == -3)
        #expect(CycleCalculator.status(for: try repository.load(), on: day(10), calendar: calendar) == model.status)
    }

    @Test func noDataPickWritesAnEmptyLog() throws {
        let repository = temporaryRepository()
        _ = try seedLog(in: repository)
        let model = makeModel(repository: repository)
        model.applyDevCycle(.noData)
        #expect(model.status == nil)
        #expect(try repository.load().starts.isEmpty)
    }

    @Test func screenOverrideMatchesTheSavedLogForEveryPick() throws {
        let repository = temporaryRepository()
        let model = makeModel(repository: repository)
        for cycle in DevSceneOverride.Cycle.allCases where cycle != .live {
            model.applyDevCycle(cycle)
            let shown = DevSceneOverride(cycle: cycle).status(live: nil, now: day(10), calendar: calendar)
            #expect(shown == model.status)
            #expect(CycleCalculator.status(for: try repository.load(), on: day(10), calendar: calendar) == shown)
        }
    }

    // MARK: Live restores the log from before the first non-Live pick

    @Test func livePickRestoresTheLogFromBeforeTheFirstPick() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        let model = makeModel(repository: repository)
        model.applyDevCycle(.period)
        model.applyDevCycle(.noPeriod)
        model.applyDevCycle(.late)
        model.applyDevCycle(.live)
        #expect(model.log == seeded)
        #expect(try repository.load() == seeded)
        #expect(!DevLogBackupStore(repositoryURL: repository.fileURL).exists)
    }

    @Test func resetRestoresTheLogAfterAPick() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        let model = makeModel(repository: repository)
        model.applyDevCycle(.noData)
        model.restoreDevLog()
        #expect(model.log == seeded)
        #expect(try repository.load() == seeded)
    }

    @Test func liveWithoutAPickLeavesTheSavedLogAlone() throws {
        let repository = temporaryRepository()
        _ = try seedLog(in: repository)
        let before = try repository.loadSnapshot()
        let model = makeModel(repository: repository)
        model.applyDevCycle(.live)
        #expect(try repository.loadSnapshot() == before)
    }

    // MARK: Writes go through the same path as a logged start, so they sync

    @Test func devPickIsSentToTheCompanionWithItsChangeTime() throws {
        let repository = temporaryRepository()
        let channel = InMemoryPeriodLogCompanionChannel()
        let model = makeModel(repository: repository)
        model.startCompanionSync(channel)
        model.applyDevCycle(.period)
        #expect(channel.sent.last?.log == model.log)
        #expect(channel.sent.last?.updatedAt == day(10))
    }

    @Test func devPickIsSyncedToTheSharedCopy() async throws {
        let repository = temporaryRepository()
        let remote = InMemoryPeriodLogRemoteStore()
        let synchronizer = PeriodLogSynchronizer(repository: repository, remote: remote)
        let model = makeModel(repository: repository, synchronizer: synchronizer)
        model.applyDevCycle(.noPeriod)
        await model.synchronize()
        #expect(remote.snapshot?.log == model.log)
    }

    // MARK: Sad paths are logged

    @Test func unreadableLogIsNotOverwrittenAndTheFailureIsLogged() throws {
        let repository = temporaryRepository()
        try FileManager.default.createDirectory(at: repository.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: repository.fileURL)
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        // The load-failure block stops the pick before any backup is attempted.
        #expect(observability.events.contains("viewModel.write.blocked"))
        #expect(model.errorMessage == "Could not read saved data.")
        #expect(model.log.starts.isEmpty)
        #expect(try Data(contentsOf: repository.fileURL) == Data("broken".utf8))
        #expect(!DevLogBackupStore(repositoryURL: repository.fileURL).exists)
    }

    @Test func failedDevWriteIsLogged() throws {
        let repository = temporaryRepository()
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        #expect(observability.events.isEmpty)
        // Replace the saved file with a directory so the next write cannot land there.
        try FileManager.default.removeItem(at: repository.fileURL)
        try FileManager.default.createDirectory(at: repository.fileURL, withIntermediateDirectories: true)
        model.applyDevCycle(.noPeriod)
        #expect(observability.events.contains("viewModel.save.failed"))
        #expect(model.errorMessage == "Could not save. Try again.")
    }

    @Test func failedRestoreIsLoggedAndTheBackupIsKept() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        let backup = DevLogBackupStore(repositoryURL: repository.fileURL)
        try Data("broken".utf8).write(to: backup.fileURL)
        model.applyDevCycle(.live)
        #expect(observability.events.contains("devCycle.restore.failed"))
        #expect(model.log != seeded)
        #expect(backup.exists)
    }

    @Test(.enabled(if: PermissionTestGate.canEnforcePermissions)) func backupWriteFailureRefusesThePickAndLogs() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        let folder = repository.fileURL.deletingLastPathComponent()
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path) }
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        #expect(observability.events == ["devCycle.backup.failed"])
        #expect(model.errorMessage == "Could not save. Try again.")
        #expect(model.log == seeded)
        #expect(try repository.load() == seeded)
    }

    @Test(.enabled(if: PermissionTestGate.canEnforcePermissions)) func failedBackupDeleteIsLoggedAndTheLogStillRestores() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        let backup = DevLogBackupStore(repositoryURL: repository.fileURL)
        // An immutable file cannot be removed, so the delete fails while the restore itself succeeds.
        try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: backup.fileURL.path)
        defer { try? FileManager.default.setAttributes([.immutable: false], ofItemAtPath: backup.fileURL.path) }
        model.restoreDevLog()
        #expect(observability.events == ["devCycle.backup.delete.failed"])
        #expect(model.log == seeded)
        #expect(try repository.load() == seeded)
        #expect(backup.exists)
    }

    @Test(.enabled(if: PermissionTestGate.canEnforcePermissions)) func unreadableBackupOnRestoreIsLoggedAndKept() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        let backup = DevLogBackupStore(repositoryURL: repository.fileURL)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: backup.fileURL.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup.fileURL.path) }
        model.restoreDevLog()
        #expect(observability.events == ["devCycle.restore.failed"])
        #expect(model.log != seeded)
        #expect(backup.exists)
    }

    @Test func failedSaveOnRestoreIsLoggedAndTheBackupIsKept() throws {
        let repository = temporaryRepository()
        _ = try seedLog(in: repository)
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        // Replace the saved file with a directory so the restored log cannot be written there.
        try FileManager.default.removeItem(at: repository.fileURL)
        try FileManager.default.createDirectory(at: repository.fileURL, withIntermediateDirectories: true)
        model.restoreDevLog()
        #expect(observability.events == ["viewModel.save.failed"])
        #expect(model.errorMessage == "Could not save. Try again.")
        #expect(DevLogBackupStore(repositoryURL: repository.fileURL).exists)
    }

    // MARK: Reset restores once, and works after a relaunch

    @Test func secondResetAfterRestoreIsSilent() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        let observability = RecordingObservabilityService()
        let model = makeModel(repository: repository, observability: observability)
        model.applyDevCycle(.period)
        model.restoreDevLog()
        model.restoreDevLog()
        #expect(observability.events.isEmpty)
        #expect(model.log == seeded)
    }

    @Test func relaunchedModelResetRestoresTheLogFromBeforeThePick() throws {
        let repository = temporaryRepository()
        let seeded = try seedLog(in: repository)
        makeModel(repository: repository).applyDevCycle(.period)
        let relaunched = makeModel(repository: repository)
        #expect(relaunched.log != seeded)
        relaunched.restoreDevLog()
        #expect(relaunched.log == seeded)
        #expect(try repository.load() == seeded)
        #expect(!DevLogBackupStore(repositoryURL: repository.fileURL).exists)
    }
}
#endif
